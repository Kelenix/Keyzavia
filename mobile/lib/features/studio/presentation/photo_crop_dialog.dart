import 'dart:io';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/studio_theme.dart';

/// Step 2 of INTAKE §9: the user moves and zooms the photo behind a frame with the keyboard's
/// proportions ([aspect], width / height). The new crop, or null if the user closed the screen.
Future<PhotoCrop?> showPhotoCrop(
  BuildContext context, {
  required File photo,
  required Size photoSize,
  required PhotoCrop crop,
  required double aspect,
}) => showDialog<PhotoCrop>(
  context: context,
  builder: (context) => Dialog.fullscreen(
    child: _PhotoCrop(photo: photo, photoSize: photoSize, crop: crop, aspect: aspect),
  ),
);

class _PhotoCrop extends StatefulWidget {
  const _PhotoCrop({
    required this.photo,
    required this.photoSize,
    required this.crop,
    required this.aspect,
  });

  final File photo;
  final Size photoSize;
  final PhotoCrop crop;
  final double aspect;

  @override
  State<_PhotoCrop> createState() => _PhotoCropState();
}

class _PhotoCropState extends State<_PhotoCrop> {
  late PhotoCrop _crop = widget.crop;
  late PhotoCrop _start = _crop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = widget.photoSize;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(l10n.studioReframe),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _crop),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
      // Not scrollable: a vertical move belongs to the photo.
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.studioReframeHint),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: widget.aspect,
              child: LayoutBuilder(
                builder: (context, box) {
                  final area = _crop.area(size, widget.aspect);
                  final scale = box.maxWidth / area.width;
                  return GestureDetector(
                    onScaleStart: (_) => _start = _crop,
                    // The pinch counts from its start; the move, from the last update.
                    onScaleUpdate: (details) => setState(
                      () => _crop = PhotoCrop(
                        zoom: _start.zoom * details.scale,
                        center: _crop.center,
                      ).moved(size, widget.aspect, shift: -details.focalPointDelta / scale),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        children: [
                          Positioned(
                            left: -area.left * scale,
                            top: -area.top * scale,
                            width: size.width * scale,
                            height: size.height * scale,
                            child: Image.file(
                              widget.photo,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
