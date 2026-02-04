import 'package:flutter/material.dart';

class SwipeToDeleteItem extends StatefulWidget {
  final Widget child;
  final VoidCallback onDelete;
  final double threshold;
  final double maxSwipeDistance;

  const SwipeToDeleteItem({
    Key? key,
    required this.child,
    required this.onDelete,
    this.threshold = 80,
    this.maxSwipeDistance = 150,
  }) : super(key: key);

  @override
  _SwipeToDeleteItemState createState() => _SwipeToDeleteItemState();
}

class _SwipeToDeleteItemState extends State<SwipeToDeleteItem> with SingleTickerProviderStateMixin {
  double _offsetX = 0;
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 200),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _animation.addListener(() {
      setState(() {
        _offsetX = _animation.value;
      });
    });
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_isAnimating) return;
    
    setState(() {
      _offsetX += details.delta.dx;
      // 限制最大滑动距离，只允许向左滑动
      if (_offsetX > 0) _offsetX = 0;
      if (_offsetX < -widget.maxSwipeDistance) _offsetX = -widget.maxSwipeDistance;
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_isAnimating) return;
    
    if (_offsetX.abs() > widget.threshold) {
      // 执行删除
      _animateToDelete();
    } else {
      // 回弹
      _resetPosition();
    }
  }

  void _animateToDelete() {
    _isAnimating = true;
    _animation = Tween<double>(
      begin: _offsetX,
      end: -widget.maxSwipeDistance,
    ).animate(_animation);
    _controller.forward(from: 0).then((_) {
      widget.onDelete();
      _resetPosition();
    });
  }

  void _resetPosition() {
    _isAnimating = true;
    _animation = Tween<double>(
      begin: _offsetX,
      end: 0,
    ).animate(_animation);
    _controller.forward(from: 0).then((_) {
      _isAnimating = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 删除按钮背景
        Positioned.fill(
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: widget.maxSwipeDistance,
              color: Colors.red,
              child: Center(
                child: Text('删除', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ),
        ),
        // 可拖动的列表项
        GestureDetector(
          onHorizontalDragUpdate: _onHorizontalDragUpdate,
          onHorizontalDragEnd: _onHorizontalDragEnd,
          behavior: HitTestBehavior.opaque,
          child: Transform.translate(
            offset: Offset(_offsetX, 0),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
