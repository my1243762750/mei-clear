import 'package:flutter/material.dart';
import '../models/contact.dart';

class AddressBookPage extends StatefulWidget {
  const AddressBookPage({Key? key}) : super(key: key);

  @override
  _AddressBookPageState createState() => _AddressBookPageState();
}

class _AddressBookPageState extends State<AddressBookPage> {
  late Map<String, List<Contact>> _groupedContacts;
  late List<String> _alphabetList;
  late ScrollController _scrollController;
  String _currentLetter = '';
  bool _showLetterIndicator = false;
  
  // 存储每个字母分组的滚动位置
  final Map<String, GlobalKey> _sectionKeys = {};

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    
    // 生成并分组联系人
    final contacts = generateMockContacts();
    _groupedContacts = groupContactsByLetter(contacts);
    _alphabetList = _groupedContacts.keys.toList();
    
    // 为每个字母分组创建GlobalKey
    for (var letter in _alphabetList) {
      _sectionKeys[letter] = GlobalKey();
    }
  }

  void _onScroll() {
    // 找到当前可见的字母分组
    String currentLetter = '';
    bool found = false;
    
    for (var letter in _alphabetList) {
      final key = _sectionKeys[letter];
      if (key != null) {
        final renderBox = key.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox != null) {
          final position = renderBox.localToGlobal(Offset.zero);
          if (position.dy >= 0 && position.dy < 100) {
            currentLetter = letter;
            found = true;
            break;
          }
        }
      }
    }
    
    if (found && currentLetter != _currentLetter) {
      setState(() {
        _currentLetter = currentLetter;
      });
    }
  }

  void _scrollToLetter(String letter) {
    setState(() {
      _showLetterIndicator = true;
      _currentLetter = letter;
    });
    
    // 滚动到对应字母分组
    final key = _sectionKeys[letter];
    if (key != null) {
      final context = key.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
    
    // 300ms后隐藏字母指示器
    Future.delayed(Duration(milliseconds: 300), () {
      setState(() {
        _showLetterIndicator = false;
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('通讯录'),
        backgroundColor: Colors.blue,
      ),
      body: Stack(
        children: [
          // 联系人列表
          ListView.builder(
            controller: _scrollController,
            itemCount: _groupedContacts.length,
            itemBuilder: (context, index) {
              final letter = _alphabetList[index];
              final contacts = _groupedContacts[letter]!;
              
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 字母分组标题
                  Container(
                    key: _sectionKeys[letter],
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    color: Colors.grey[200],
                    child: Text(
                      letter,
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]),
                    ),
                  ),
                  // 联系人列表项
                  ...contacts.map((contact) => ContactItem(contact: contact)).toList(),
                ],
              );
            },
          ),
          
          // 侧边栏字母索引
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: AlphabetIndex(
              alphabetList: _alphabetList,
              currentLetter: _currentLetter,
              onLetterTap: _scrollToLetter,
            ),
          ),
          
          // 滚动时的字母提示
          if (_showLetterIndicator) LetterIndicator(letter: _currentLetter),
        ],
      ),
    );
  }
}

// 联系人列表项
class ContactItem extends StatelessWidget {
  final Contact contact;
  
  const ContactItem({Key? key, required this.contact}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.blue,
        child: Text(
          contact.name.isNotEmpty ? contact.name[0] : '?',
          style: TextStyle(color: Colors.white),
        ),
      ),
      title: Text(contact.name),
      subtitle: Text(contact.phoneNumber),
      trailing: Icon(Icons.chevron_right, color: Colors.grey),
      onTap: () {
        // 点击联系人的处理逻辑
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('点击了 ${contact.name}')),
        );
      },
    );
  }
}

// 侧边栏字母索引
class AlphabetIndex extends StatelessWidget {
  final List<String> alphabetList;
  final String currentLetter;
  final Function(String) onLetterTap;
  
  const AlphabetIndex({
    Key? key,
    required this.alphabetList,
    required this.currentLetter,
    required this.onLetterTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: alphabetList.map((letter) {
        return GestureDetector(
          onTap: () => onLetterTap(letter),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 3, horizontal: 6),
            child: Text(
              letter,
              style: TextStyle(
                fontSize: 12,
                color: letter == currentLetter ? Colors.blue : Colors.grey[600],
                fontWeight: letter == currentLetter ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// 字母提示组件
class LetterIndicator extends StatelessWidget {
  final String letter;
  
  const LetterIndicator({Key? key, required this.letter}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Center(
          child: Text(
            letter,
            style: TextStyle(
              fontSize: 48,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
