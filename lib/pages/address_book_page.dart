import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/contact.dart';

class AddressBookPage extends StatefulWidget {
  const AddressBookPage({Key? key}) : super(key: key);

  @override
  _AddressBookPageState createState() => _AddressBookPageState();
}

class _AddressBookPageState extends State<AddressBookPage> {
  late ScrollController _scrollController;
  
  List<dynamic> _flatList = [];
  Map<String, double> _letterOffsets = {};
  List<String> _alphabetList = [];
  
  String _currentLetter = '';
  bool _showLetterIndicator = false;
  bool _isDraggingIndexBar = false;
  bool _isLoading = true;

  // 【核心修改】统一高度，配合 itemExtent
  final double _headerHeight = 60.0;
  final double _itemHeight = 60.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _loadDataAsync();
  }

  Future<void> _loadDataAsync() async {
    try {
      // 后台生成 5000 条数据
      final result = await compute(ContactDataWorker.prepareData, 5000);
      
      if (!mounted) return;
      setState(() {
        _flatList = result['flatList'];
        _letterOffsets = result['letterOffsets'];
        _alphabetList = result['alphabetList'];
        if (_alphabetList.isNotEmpty) {
          _currentLetter = _alphabetList.first;
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading data: $e");
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isDraggingIndexBar || _flatList.isEmpty) return;

    // 使用二分查找快速定位字母，减少主线程 CPU 消耗
    String newLetter = _binarySearchLetter(_scrollController.offset);

    if (newLetter != _currentLetter && newLetter.isNotEmpty) {
      setState(() {
        _currentLetter = newLetter;
      });
    }
  }

  String _binarySearchLetter(double offset) {
    int low = 0;
    int high = _alphabetList.length - 1;
    String result = _alphabetList.first;

    while (low <= high) {
      int mid = (low + high) ~/ 2;
      String letter = _alphabetList[mid];
      double startOffset = _letterOffsets[letter]!;
      
      double endOffset = (mid < _alphabetList.length - 1)
          ? _letterOffsets[_alphabetList[mid + 1]]!
          : double.infinity;

      if (offset >= startOffset && offset < endOffset) {
        return letter;
      } else if (offset < startOffset) {
        high = mid - 1;
      } else {
        low = mid + 1;
        result = letter;
      }
    }
    return result;
  }

  void _jumpToLetter(String letter) {
    if (_letterOffsets.containsKey(letter)) {
      double targetOffset = _letterOffsets[letter]!;
      double maxScroll = _scrollController.position.maxScrollExtent;
      if (targetOffset > maxScroll) targetOffset = maxScroll;
      _scrollController.jumpTo(targetOffset);
    }
  }

  void _handleIndexBarTouch(double localDy, double barTotalHeight) {
    if (_alphabetList.isEmpty) return;
    double percent = localDy / barTotalHeight;
    int index = (percent * _alphabetList.length).floor();
    index = index.clamp(0, _alphabetList.length - 1);
    String letter = _alphabetList[index];

    if (_currentLetter != letter) {
      setState(() {
        _currentLetter = letter;
        _showLetterIndicator = true;
      });
      _jumpToLetter(letter);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('极致丝滑通讯录 (5000条)')),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                ListView.builder(
                  controller: _scrollController,
                  itemCount: _flatList.length,
                  
                  // 🔥【核武器优化】🔥
                  // 强制所有 Item (Header 和 Contact) 高度都为 60.0
                  // 这让 Flutter 跳过测量步骤，直接 O(1) 定位。
                  itemExtent: 60.0, 
                  
                  itemBuilder: (context, index) {
                    final item = _flatList[index];

                    if (item is String) {
                      // 渲染 Header (高度 60)
                      return Container(
                        // 不再需要显式设置 height，因为 itemExtent 已经控制了
                        color: Colors.grey[100], 
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.centerLeft, // 文字居左垂直居中
                        child: Text(
                          item, 
                          style: const TextStyle(
                            fontWeight: FontWeight.w900, 
                            color: Colors.black87,
                            fontSize: 18, // 稍微加大字体，更像标题
                          )
                        ),
                      );
                    } else if (item is Contact) {
                      // 渲染 Contact (高度 60)
                      // 【优化】RepaintBoundary 减少重绘
                      return RepaintBoundary(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(bottom: BorderSide(color: Colors.black12, width: 0.5)),
                          ),
                          child: ListTile(
                            // 调整布局以适应 60 高度
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            visualDensity: const VisualDensity(vertical: 2), // 稍微撑开一点内容
                            leading: CircleAvatar(
                              backgroundColor: Colors.blueAccent,
                              child: Text(item.name[0], style: const TextStyle(color: Colors.white)),
                            ),
                            title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(item.phoneNumber, style: TextStyle(color: Colors.grey[400])),
                          ),
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                ),
                
                // 右侧索引条 (保持不变)
                Positioned(
                  right: 0, top: 40, bottom: 40, width: 35,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragDown: (d) { setState(()=>_isDraggingIndexBar=true); _handleIndexBarTouch(d.localPosition.dy, constraints.maxHeight); },
                        onVerticalDragUpdate: (d) => _handleIndexBarTouch(d.localPosition.dy, constraints.maxHeight),
                        onVerticalDragEnd: (_) => setState(() { _isDraggingIndexBar=false; _showLetterIndicator=false; }),
                        onTapUp: (_) => setState(() { _isDraggingIndexBar=false; _showLetterIndicator=false; }),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: _alphabetList.map((l) => Text(
                            l, 
                            style: TextStyle(fontSize: 11, fontWeight: l==_currentLetter?FontWeight.bold:FontWeight.normal, color: l==_currentLetter?Colors.blue:Colors.grey[600])
                          )).toList(),
                        ),
                      );
                    },
                  ),
                ),

                // 中间提示 (保持不变)
                if (_showLetterIndicator)
                  Center(child: Container(width: 80, height: 80, decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)), alignment: Alignment.center, child: Text(_currentLetter, style: const TextStyle(fontSize: 40, color: Colors.white)))),
              ],
            ),
    );
  }
}