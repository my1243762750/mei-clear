import 'package:flutter/material.dart';
import '../models/contact.dart';

class AddressBookPage extends StatefulWidget {
  const AddressBookPage({Key? key}) : super(key: key);

  @override
  _AddressBookPageState createState() => _AddressBookPageState();
}

class _AddressBookPageState extends State<AddressBookPage> {
  // 滚动控制器
  late ScrollController _scrollController;
  
  // 核心数据源：扁平化后的列表，包含 Header(String) 和 Contact对象
  final List<dynamic> _flatList = [];
  
  // 核心字典：存储每个字母对应的 Y轴 滚动偏移量
  // 例如: { "A": 0.0, "B": 150.0, "C": 480.0 ... }
  final Map<String, double> _letterOffsets = {};
  
  // 字母索引列表
  List<String> _alphabetList = [];
  
  // 状态变量
  String _currentLetter = '';
  bool _showLetterIndicator = false;
  bool _isDraggingIndexBar = false; // 防抖锁：是否正在拖拽右侧

  // --- 样式常量 (必须固定高度，核心算法依赖于此) ---
  final double _headerHeight = 40.0; // 分组标题高度
  final double _itemHeight = 60.0;   // 联系人行高

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    
    // 1. 生成并处理数据
    _prepareData();

    // 2. 监听滚动 (实现左滚 -> 右显)
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// 核心算法：预计算所有偏移量
  void _prepareData() {
    // 获取原始数据
    final contacts = generateMockContacts();
    final groupedContacts = groupContactsByLetter(contacts);
    _alphabetList = groupedContacts.keys.toList();

    _flatList.clear();
    _letterOffsets.clear();
    
    double currentScrollOffset = 0.0;

    for (var letter in _alphabetList) {
      // 1. 记录当前字母的绝对偏移量
      _letterOffsets[letter] = currentScrollOffset;

      // 2. 添加分组头 (Header)
      _flatList.add(letter); // 存入 String 表示头部
      currentScrollOffset += _headerHeight; // 累加高度

      // 3. 添加该组下的所有联系人
      final groupList = groupedContacts[letter]!;
      for (var contact in groupList) {
        _flatList.add(contact); // 存入 Contact 对象
        currentScrollOffset += _itemHeight; // 累加高度
      }
    }

    if (_alphabetList.isNotEmpty) {
      _currentLetter = _alphabetList.first;
    }
  }

  /// 滚动监听回调
  void _onScroll() {
    // 如果手指正在拖拽右侧索引条，暂时忽略左侧滚动的监听，防止逻辑冲突导致跳动
    if (_isDraggingIndexBar) return;

    double offset = _scrollController.offset;
    
    // 区间查找算法：找到当前 offset 落在哪个字母的区间内
    // 比如 A:0, B:200, C:500。 如果 offset 是 300，那就是 B。
    String newLetter = _alphabetList.first;
    
    for (var letter in _alphabetList) {
      double startOffset = _letterOffsets[letter] ?? 0.0;
      if (offset >= startOffset) {
        newLetter = letter;
      } else {
        // 超过了当前字母的起始点，说明是上一个字母，停止循环
        break;
      }
    }

    if (newLetter != _currentLetter) {
      setState(() {
        _currentLetter = newLetter;
      });
    }
  }

  /// 跳转到指定字母
  void _jumpToLetter(String letter) {
    if (_letterOffsets.containsKey(letter)) {
      double targetOffset = _letterOffsets[letter]!;
      
      // 边界保护：防止跳到超出列表底部的位置
      double maxScroll = _scrollController.position.maxScrollExtent;
      if (targetOffset > maxScroll) targetOffset = maxScroll;

      _scrollController.jumpTo(targetOffset);
    }
  }

  /// 处理右侧索引条的触摸/拖拽
  void _handleIndexBarTouch(double localDy, double barTotalHeight) {
    // 算出百分比
    double percent = localDy / barTotalHeight;
    // 算出下标
    int index = (percent * _alphabetList.length).floor();
    // 钳制范围 (0 ~ length-1)
    index = index.clamp(0, _alphabetList.length - 1);
    
    String letter = _alphabetList[index];

    if (_currentLetter != letter) {
      setState(() {
        _currentLetter = letter;
        _showLetterIndicator = true;
      });
      // 触发左侧列表滚动
      _jumpToLetter(letter);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('纯原生通讯录'),
        backgroundColor: Colors.blue,
      ),
      body: Stack(
        children: [
          // 1. 左侧列表 (使用扁平化数据)
          ListView.builder(
            controller: _scrollController,
            itemCount: _flatList.length,
            // 优化：虽然我们没有设置 itemExtent (因为高度不一)，
            // 但我们在 itemBuilder 里严格遵守了预计算的高度 (_headerHeight 和 _itemHeight)
            itemBuilder: (context, index) {
              final item = _flatList[index];

              // 渲染分组头部
              if (item is String) {
                return Container(
                  height: _headerHeight, // 必须与计算逻辑一致
                  color: Colors.grey[200],
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item,
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      color: Colors.grey[700]
                    ),
                  ),
                );
              } 
              // 渲染联系人项
              else if (item is Contact) {
                return Container(
                  height: _itemHeight, // 必须与计算逻辑一致
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.black12, width: 0.5)),
                  ),
                  child: ListTile(
                    // 强制 ListTile 高度适应 Container，去除默认 Padding
                    dense: true, 
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    visualDensity: const VisualDensity(vertical: 2), // 微调高度以填满60
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue,
                      child: Text(
                        item.name.isNotEmpty ? item.name[0] : '?',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(item.name),
                    subtitle: Text(item.phoneNumber),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('点击了 ${item.name}'), duration: const Duration(milliseconds: 500)),
                      );
                    },
                  ),
                );
              }
              return const SizedBox();
            },
          ),

          // 2. 右侧字母索引条
          Positioned(
            right: 0,
            top: 40,
            bottom: 40,
            width: 35,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final totalHeight = constraints.maxHeight;
                
                return GestureDetector(
                  behavior: HitTestBehavior.opaque, // 确保空白区域也能响应
                  onVerticalDragDown: (details) {
                    setState(() => _isDraggingIndexBar = true);
                    _handleIndexBarTouch(details.localPosition.dy, totalHeight);
                  },
                  onVerticalDragUpdate: (details) {
                    _handleIndexBarTouch(details.localPosition.dy, totalHeight);
                  },
                  onVerticalDragEnd: (_) {
                    setState(() {
                      _isDraggingIndexBar = false;
                      _showLetterIndicator = false;
                    });
                  },
                  onTapUp: (_) {
                    setState(() {
                      _isDraggingIndexBar = false;
                      _showLetterIndicator = false;
                    });
                  },
                  // 索引条 UI
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: _alphabetList.map((letter) {
                      final isSelected = letter == _currentLetter;
                      return Text(
                        letter,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.blue : Colors.grey[600],
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),

          // 3. 中间的大字母提示
          if (_showLetterIndicator)
            Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  _currentLetter,
                  style: const TextStyle(
                    fontSize: 40,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}