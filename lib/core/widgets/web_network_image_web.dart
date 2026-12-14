import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

Widget? buildWebNetworkImage({
  required String url,
  required Widget placeholder,
  double? width,
  double? height,
  BoxFit fit = BoxFit.contain,
  bool isCircle = false,
}) {
  return _WebNetworkImage(
    url: url,
    placeholder: placeholder,
    width: width,
    height: height,
    fit: fit,
    isCircle: isCircle,
  );
}

class _WebNetworkImage extends StatefulWidget {
  const _WebNetworkImage({
    required this.url,
    required this.placeholder,
    this.width,
    this.height,
    required this.fit,
    required this.isCircle,
  });

  final String url;
  final Widget placeholder;
  final double? width;
  final double? height;
  final BoxFit fit;
  final bool isCircle;

  @override
  State<_WebNetworkImage> createState() => _WebNetworkImageState();
}

class _WebNetworkImageState extends State<_WebNetworkImage> {
  bool _isLoaded = false;
  bool _hasError = false;
  StreamSubscription<web.Event>? _loadSub;
  StreamSubscription<web.Event>? _errorSub;

  @override
  void didUpdateWidget(covariant _WebNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _loadSub?.cancel();
      _errorSub?.cancel();
      _isLoaded = false;
      _hasError = false;
    }
  }

  @override
  void dispose() {
    _loadSub?.cancel();
    _errorSub?.cancel();
    super.dispose();
  }

  String _cssObjectFit(BoxFit fit) {
    switch (fit) {
      case BoxFit.cover:
        return 'cover';
      case BoxFit.fill:
        return 'fill';
      case BoxFit.scaleDown:
        return 'scale-down';
      case BoxFit.none:
        return 'none';
      case BoxFit.contain:
      case BoxFit.fitWidth:
      case BoxFit.fitHeight:
        return 'contain';
    }
  }

  // Render elemen img HTML agar gambar bebas blokir CORS di browser
  void _configureElement(Object element) {
    final img = element as web.HTMLImageElement;
    img.alt = '';
    img.style
      ..width = '100%'
      ..height = '100%'
      ..display = 'block'
      ..objectFit = _cssObjectFit(widget.fit)
      ..pointerEvents = 'none'
      ..userSelect = 'none'
      ..borderRadius = widget.isCircle ? '50%' : '';

    _loadSub?.cancel();
    _errorSub?.cancel();

    _loadSub = img.onLoad.listen((_) {
      if (mounted && !_isLoaded) {
        setState(() => _isLoaded = true);
      }
    });
    _errorSub = img.onError.listen((_) {
      if (mounted && !_hasError) {
        setState(() => _hasError = true);
      }
    });

    img.src = widget.url;
    if (img.complete && img.naturalWidth > 0 && mounted) {
      _isLoaded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!_isLoaded || _hasError) widget.placeholder,
          if (!_hasError)
            HtmlElementView.fromTagName(
              key: ValueKey('${widget.url}|${widget.fit.name}|${widget.isCircle}'),
              tagName: 'img',
              hitTestBehavior: PlatformViewHitTestBehavior.transparent,
              onElementCreated: _configureElement,
            ),
        ],
      ),
    );
  }
}
