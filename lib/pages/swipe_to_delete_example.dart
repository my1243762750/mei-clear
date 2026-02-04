import 'package:flutter/material.dart';
import '../widgets/swipe_to_delete_item.dart';

class SwipeToDeleteExample extends StatefulWidget {
  const SwipeToDeleteExample({Key? key}) : super(key: key);

  @override
  _SwipeToDeleteExampleState createState() => _SwipeToDeleteExampleState();
}

class _SwipeToDeleteExampleState extends State<SwipeToDeleteExample> {
  late List<String> _items;

  @override
  void initState() {
    super.initState();
    // 初始化测试数据
    _items = List.generate(20, (index) => '列表项 ${index + 1}');
  }

  void _deleteItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
    // 显示删除成功提示
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已删除'), duration: Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('左滑删除示例'),
        backgroundColor: Colors.blue,
      ),
      body: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (context, index) {
          return SwipeToDeleteItem(
            onDelete: () => _deleteItem(index),
            child: Container(
              color: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      _items[index],
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
