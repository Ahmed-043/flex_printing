self.onmessage = async (event) => {
  const data = event.data || {};
  const id = data.id;

  try {
    const input = data.bytes;
    const inputBytes =
      input instanceof Uint8Array ? input : new Uint8Array(input);
    const originalLength = inputBytes.byteLength;

    if (originalLength <= 180 * 1024 && originalLength >= 70 * 1024) {
      const passthrough = inputBytes.slice().buffer;
      self.postMessage([id, passthrough, null], [passthrough]);
      return;
    }
    if (originalLength < 70 * 1024) {
      const passthrough = inputBytes.slice().buffer;
      self.postMessage([id, passthrough, null], [passthrough]);
      return;
    }

    if (
      typeof OffscreenCanvas === 'undefined' ||
      typeof createImageBitmap === 'undefined'
    ) {
      throw new Error('Required worker image APIs are unavailable.');
    }

    const blob = new Blob([inputBytes]);

    let bitmap;
    try {
      bitmap = await createImageBitmap(blob);
    } catch (error) {
      throw new Error(
        error && error.message ? error.message : String(error)
      );
    }

    const scales = [1.0, 0.75, 0.5, 0.35];
    const qualities = [0.9, 0.75, 0.6];
    let targetBuffer = null;

    for (const scale of scales) {
      const targetWidth = Math.max(1, Math.round(bitmap.width * scale));
      const targetHeight = Math.max(1, Math.round(bitmap.height * scale));

      const canvas = new OffscreenCanvas(targetWidth, targetHeight);
      const context = canvas.getContext('2d');
      if (!context) continue;

      context.imageSmoothingEnabled = true;
      context.imageSmoothingQuality = 'high';
      context.drawImage(
        bitmap,
        0,
        0,
        bitmap.width,
        bitmap.height,
        0,
        0,
        targetWidth,
        targetHeight,
      );

      for (const quality of qualities) {
        const compressedBlob = await canvas.convertToBlob({
          type: 'image/jpeg',
          quality,
        });
        const buffer = await compressedBlob.arrayBuffer();
        targetBuffer = buffer;

        if (buffer.byteLength <= 180 * 1024) {
          bitmap.close();
          self.postMessage([id, targetBuffer, null], [targetBuffer]);
          return;
        }
      }
    }

    bitmap.close();
    self.postMessage([id, targetBuffer, null], [targetBuffer]);
  } catch (error) {
    self.postMessage([id, null, error && error.message ? error.message : String(error)]);
  }
};
