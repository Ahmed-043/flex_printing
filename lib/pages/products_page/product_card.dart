import 'dart:async';
import 'dart:typed_data';

import 'package:flex_printing/models/System/system.dart';
import 'package:flex_printing/models/product/product_record.dart';
import 'package:flex_printing/services/product_service.dart';
import 'package:flex_printing/shared_widgets/scaled_container.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flex_printing/services/image_cache.dart';

import 'delete_dialog.dart';

enum DragTargetAction { delete, edit }

class ProductCard extends StatefulWidget {
  final ProductRecord product;
  final VoidCallback? onDeleted;

  const ProductCard({super.key, required this.product, this.onDeleted});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  Uint8List? _imageBytes;
  bool _isLoading = false;
  int _requestId = 0;
  bool _isHovered = false;

  OverlayEntry? _dropOverlayEntry;
  ValueNotifier<DragTargetAction?>? _activeActionNotifier;

  void _startDropOverlay(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    _activeActionNotifier = ValueNotifier<DragTargetAction?>(null);

    _dropOverlayEntry = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: size.height * 0.25,
          child: Material(
            color: Colors.black54.withAlpha(120),
            child: ValueListenableBuilder<DragTargetAction?>(
              valueListenable: _activeActionNotifier!,
              builder: (context, activeAction, child) {
                final isDeleteActive = activeAction == DragTargetAction.delete;
                final isEditActive = activeAction == DragTargetAction.edit;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned(
                      bottom: 12,
                      child: Text(
                        'Drag to top zone to Delete or Edit',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Left: Delete Zone
                        AnimatedScale(
                          scale: isDeleteActive ? 1.25 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: isDeleteActive
                                  ? Colors.red
                                  : Colors.red.withAlpha(140),
                              shape: BoxShape.circle,
                              boxShadow: [
                                if (isDeleteActive)
                                  const BoxShadow(
                                    color: Colors.redAccent,
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                              ],
                            ),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                        // Right: Edit Zone
                        AnimatedScale(
                          scale: isEditActive ? 1.25 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: isEditActive
                                  ? Colors.orangeAccent
                                  : Colors.orangeAccent.withAlpha(140),
                              shape: BoxShape.circle,
                              boxShadow: [
                                if (isEditActive)
                                  const BoxShadow(
                                    color: Colors.amber,
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                              ],
                            ),
                            child: const Icon(
                              Icons.edit,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    Overlay.of(context).insert(_dropOverlayEntry!);
  }

  void _updateDropOverlay(DragUpdateDetails details) {
    if (_activeActionNotifier == null) return;
    final pos = details.globalPosition;
    final screenSize = MediaQuery.of(context).size;

    final leftCenter = Offset(screenSize.width * 0.25, screenSize.height * 0.125);
    final rightCenter = Offset(screenSize.width * 0.75, screenSize.height * 0.125);

    const hitRadius = 80.0;

    if ((pos - leftCenter).distance <= hitRadius) {
      _activeActionNotifier!.value = DragTargetAction.delete;
    } else if ((pos - rightCenter).distance <= hitRadius) {
      _activeActionNotifier!.value = DragTargetAction.edit;
    } else {
      _activeActionNotifier!.value = null;
    }
  }

  void _endDropOverlay(BuildContext context, Offset dropPosition) {
    final action = _activeActionNotifier?.value;
    _dropOverlayEntry?.remove();
    _dropOverlayEntry = null;
    _activeActionNotifier?.dispose();
    _activeActionNotifier = null;

    if (action == DragTargetAction.delete) {
      _handleLongPress();
    } else if (action == DragTargetAction.edit) {
      if (mounted) {
        context.go('/admin/create-product', extra: widget.product);
      }
    }
  }

  Future<void> _handleLongPress() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final connected = await ProductService.isConnected();
    if (!connected || !mounted) return;

    final action = await showDialog<dynamic>(
      context: context,
      builder: (ctx) => DeleteProductDialog(productName: widget.product.name),
    );

    if (action == 'edit' && mounted) {
      context.go('/admin/create-product', extra: widget.product);
      return;
    }

    if (action != true || !mounted) return;

    try {
      await ProductService.deleteProduct(widget.product.id);
      if (!mounted) return;

      widget.onDeleted?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.product.name} deleted successfully.'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ProductService.toUserMessage(e, action: 'delete product'),
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant ProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.firstImage?.path != widget.product.firstImage?.path) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    final path = widget.product.firstImage?.path;
    final requestId = ++_requestId;

    if (path == null || path.isEmpty) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _imageBytes = null;
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final bytes = await ImageCacheService().getImage(path);


    if (!mounted || requestId != _requestId) return;
    setState(() {
      _imageBytes = bytes;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // final dpr = MediaQuery.of(context).devicePixelRatio;
    final theme = Theme.of(context).colorScheme;
    final isAdmin = Supabase.instance.client.auth.currentUser != null;

    final cardContent = MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: ScaledContainer(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(System.isMobile ? 16 : 25),
            color: theme.primary,
            // border: Border.all(
            //   color: theme.onPrimary.withAlpha(30),
            //   width: 1.5,
            // ),
            boxShadow: [
              BoxShadow(
                color: theme.onPrimary.withAlpha(20),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            borderRadius: BorderRadius.circular(System.isMobile ? 16 : 25),
            child: InkWell(
              onTap: () {
                context.go(
                  '/products/${widget.product.id}',
                  extra: {
                    'product': widget.product,
                    'initial_image_bytes': _imageBytes,
                  },
                );
              },
              splashColor: theme.onPrimary.withAlpha(50),
              onSecondaryTap: _handleLongPress,
             // onLongPress: _handleLongPress,
              borderRadius: BorderRadius.circular(System.isMobile ? 16 : 25),
              child: Semantics(
                label: 'View ${widget.product.name} details',
                button: true,
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Hero(
                          tag: 'product-image-${widget.product.id}',
                          // flightShuttleBuilder ensures we don't try to build the destination widget
                          // until the animation is actually finished.
                          flightShuttleBuilder: (context, animation, direction, fromHero, toHero) {
                            return fromHero.widget;
                          },
                          child: Material(
                            color: Colors.transparent,
                            child: AspectRatio(
                              aspectRatio: 4 / 3,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  System.isMobile ? 16 : 25,
                                ),
                                child: (_imageBytes == null || _imageBytes!.isEmpty)
                                    ? (_isLoading
                                        ? Center(
                                            child: SizedBox(
                                              width: System.isMobile ? 34 : 56,
                                              height: System.isMobile ? 34 : 56,
                                              child: CircularProgressIndicator(
                                                color: theme.secondary,
                                                strokeWidth: 4,
                                              ),
                                            ),
                                          )
                                        : Icon(
                                            Icons.image_not_supported_rounded,
                                            size: System.isMobile ? 35 : 80,
                                            color: Theme.of(context).colorScheme.onPrimary.withAlpha(100),
                                          ))
                                    : Image.memory(
                                        _imageBytes!,
                                        fit: BoxFit.cover,
                                        filterQuality: FilterQuality.high,
                                        // cacheWidth: (System.isMobile ? 200 : 300) *
                                        //     (MediaQuery.of(context).devicePixelRatio).round(),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: System.isMobile ? 0 : 8.0,
                            ),
                            child: Center(
                              child: Hero(
                                tag: 'product-name-${widget.product.id}',
                                child: Material(
                                  color: Colors.transparent,
                                  child: Text(
                                    widget.product.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.clip,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: System.isMobile ? 16 : 26,
                                      fontWeight: FontWeight.w400,
                                      color: theme.onPrimary.withAlpha(200),
                                      height: 1.2
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (isAdmin && !System.isMobile)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: AnimatedOpacity(
                          opacity: (_isHovered || System.isMobile) ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: IgnorePointer(
                            ignoring: !(_isHovered || System.isMobile),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.orangeAccent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.edit, size: 16, color: Colors.white),
                                    tooltip: 'Edit Product',
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    padding: EdgeInsets.zero,
                                    onPressed: () {
                                      context.go('/admin/create-product', extra: widget.product);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  decoration: BoxDecoration(
                                    color: theme.error,
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.delete, size: 16, color: Colors.white),
                                    tooltip: 'Delete Product',
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    padding: EdgeInsets.zero,
                                    onPressed: _handleLongPress,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (System.isMobile && isAdmin) {
      return LongPressDraggable<ProductRecord>(
        data: widget.product,
        feedback: Material(
          color: Colors.transparent,
          child: SizedBox(
            width: 160,
            height: 150,
            child: Opacity(
              opacity: 0.85,
              child: cardContent,
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.3, child: cardContent),
        onDragStarted: () => _startDropOverlay(context),
        onDragUpdate: _updateDropOverlay,
        onDragEnd: (details) => _endDropOverlay(context, details.offset),
        onDraggableCanceled: (velocity, offset) => _endDropOverlay(context, offset),
        child: cardContent,
      );
    }

    return cardContent;
  }
}
