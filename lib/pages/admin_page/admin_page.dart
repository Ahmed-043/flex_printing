
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/System/system.dart';

import '../../shared_widgets/ui_helper.dart';
import '../root/root_widgets.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {

  @override
  void initState() {
    super.initState();
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if (!mounted) return;
    //
    //   final user = Supabase.instance.client.auth.currentUser;
    //   if (user == null) {
    //
    //   }
    // });
  }

  void _openCreateProductPage() {
    context.go('/admin/create-product');
  }

  void _openMaterialsPage() {
    context.go('/admin/materials');
  }

  void _openClientsPage() {
    context.go('/admin/clients');
  }

  void _openEventsPage() {
    context.go('/admin/events');
  }
  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(() {
          //_errorMessage = 'Sign out failed. Please try again.';
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        return AdminAuthDialog(onSuccess: (){
          setState(() {

          });
        },);
      }
    return SelectionArea(
      selectionControls: materialTextSelectionControls,
      contextMenuBuilder: (context, selectableRegionState) {
        return AdaptiveTextSelectionToolbar.selectableRegion(
          selectableRegionState: selectableRegionState,
        );
      },
      child: _landingView(context),
    );
  }

  Widget _landingView(BuildContext context) {
    final theme = Theme.of(context);

    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final isCompact = System.isMobile || screenWidth < 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 20 : 60,
        vertical: 40,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(isCompact ? 24 : 36),
                decoration: BoxDecoration(
                  color: Theme
                      .of(context)
                      .colorScheme
                      .surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(20),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: UiHelper.title(
                        context: context,
                        title: 'Admin',
                      ),
                    ),
                    const SizedBox(height: 20),
                    SelectableText(
                      'Start creating a new product from here.',
                      selectionControls: materialTextSelectionControls,
                      contextMenuBuilder: (context, editableTextState) {
                        return AdaptiveTextSelectionToolbar.editableText(
                          editableTextState: editableTextState,
                        );
                      },
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade700,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: UiHelper.button(
                        callback: _openCreateProductPage,
                        filled: true,
                        color: Colors.black,
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        elevation: 2,
                        child: Text(
                          'New Product',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 50),
                    SelectableText(
                      'Update Materials and Parts',
                      selectionControls: materialTextSelectionControls,
                      contextMenuBuilder: (context, editableTextState) {
                        return AdaptiveTextSelectionToolbar.editableText(
                          editableTextState: editableTextState,
                        );
                      },
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade700,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: UiHelper.button(
                        callback: _openMaterialsPage,
                        filled: true,
                        color: Colors.black,
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        elevation: 2,
                        child: Text(
                          'Materials & Parts',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 50),
                    SelectableText(
                      'Update Clients',
                      selectionControls: materialTextSelectionControls,
                      contextMenuBuilder: (context, editableTextState) {
                        return AdaptiveTextSelectionToolbar.editableText(
                          editableTextState: editableTextState,
                        );
                      },
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade700,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: UiHelper.button(
                        callback: _openClientsPage,
                        filled: true,
                        color: Colors.black,
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        elevation: 2,
                        child: Text(
                          'Our Clients',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 50),
                    SelectableText(
                      'Update Events',
                      selectionControls: materialTextSelectionControls,
                      contextMenuBuilder: (context, editableTextState) {
                        return AdaptiveTextSelectionToolbar.editableText(
                          editableTextState: editableTextState,
                        );
                      },
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade700,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: UiHelper.button(
                        callback: _openEventsPage,
                        filled: true,
                        color: Colors.black,
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        elevation: 2,
                        child: Text(
                          'Events',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 20),
                width: 200,
                height: 40,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    backgroundColor: theme.colorScheme.errorContainer.withAlpha(20),
                  ),
                  onPressed: _signOut,
                  child: Text('Sign Out',
                      style:
                      TextStyle(color: theme.colorScheme.secondary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}