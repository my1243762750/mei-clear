import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class InterviewScreen extends StatefulWidget {
  const InterviewScreen({super.key});

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Flutter 面试题 - 布局约束演示'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: IndexedStack(
        index: _currentTab,
        children: const [
          UnboundedConstraintsDemo(),
          IntrinsicHeightDemo(),
          LayoutBuilderDemo(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTab,
        onTap: (index) {
          setState(() {
            _currentTab = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.error_outline),
            label: '无边界约束',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.height),
            label: 'IntrinsicHeight',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view),
            label: 'LayoutBuilder',
          ),
        ],
      ),
    );
  }
}

// 必考题 1：Unbounded Constraints 错误演示
class UnboundedConstraintsDemo extends StatelessWidget {
  const UnboundedConstraintsDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _buildSectionHeader('必考题 1：Unbounded Constraints 错误'),
          _buildDescription('当一个"试图纵向无限延伸的组件"被放置在另一个"不限制高度的容器"里时，会产生约束冲突。'),
          
          const SizedBox(height: 20),
          _buildSubHeader('反面例子：会产生错误的布局'),
          _buildDescription('Column 内部放置 ListView，没有高度约束'),
          Container(
            width: double.infinity,
            height: 300,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.red, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text('这是一个 Column'),
                const SizedBox(height: 10),
                // 这里会产生 Unbounded Constraints 错误
                Expanded(
                  child: ListView.builder(
                    itemCount: 20,
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text('Item $index'),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 30),
          _buildSubHeader('解决方案 1：使用 SizedBox 指定固定高度'),
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text('解决方案：使用 SizedBox'),
                const SizedBox(height: 10),
                SizedBox(
                  height: 120,
                  child: ListView.builder(
                    itemCount: 10,
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text('Item $index'),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          _buildSubHeader('解决方案 2：使用 Expanded 占据剩余空间'),
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text('解决方案：使用 Expanded'),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: 10,
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text('Item $index'),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          _buildSubHeader('解决方案 3：使用 shrinkWrap: true'),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.orange, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text('解决方案：使用 shrinkWrap: true (性能较差)'),
                const SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 5,
                  itemBuilder: (context, index) {
                    return ListTile(
                      title: Text('Item $index'),
                    );
                  },
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// 必考题 2：IntrinsicHeight / IntrinsicWidth 的陷阱
class IntrinsicHeightDemo extends StatelessWidget {
  const IntrinsicHeightDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _buildSectionHeader('必考题 2：IntrinsicHeight 的陷阱'),
          _buildDescription('IntrinsicHeight 能让子组件在纵向上根据"最大那个子项"的高度来约束自己，但它是性能杀手。'),
          
          const SizedBox(height: 20),
          _buildSubHeader('使用示例：让三个按钮高度保持一致'),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.blue, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: IntrinsicHeight(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('短按钮'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('这是一个比较长的按钮'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('这是一个非常长的按钮文本内容'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 30),
          _buildSubHeader('性能陷阱说明'),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.yellow[100],
              border: Border.all(color: Colors.yellow[700] ?? Colors.yellow, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '⚠️ 性能警告：',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 8),
                _buildDescription('IntrinsicHeight 需要遍历布局树两次：'),
                const SizedBox(height: 8),
                _buildDescription('1. 第一次：询问所有子组件"你最少长多高？"'),
                _buildDescription('2. 第二次：进行真正的布局'),
                const SizedBox(height: 8),
                _buildDescription('普通布局只需要遍历一次树，因此 IntrinsicHeight 会显著影响性能，特别是在复杂布局中。'),
                const SizedBox(height: 8),
                _buildDescription('建议：除非万不得已，否则尽量通过固定高度或自定义 MultiChildLayoutDelegate 来解决。'),
              ],
            ),
          ),
          
          const SizedBox(height: 30),
          _buildSubHeader('替代方案：使用固定高度'),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('短按钮'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('这是一个比较长的按钮'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('这是一个非常长的按钮文本内容'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// 终极进阶题 3：LayoutBuilder 的妙用
class LayoutBuilderDemo extends StatelessWidget {
  const LayoutBuilderDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _buildSectionHeader('终极进阶题 3：LayoutBuilder 的妙用'),
          _buildDescription('LayoutBuilder 能拿到父组件传给你的 Constraints，而不是整个屏幕的大小，非常适合响应式布局。'),
          
          const SizedBox(height: 20),
          _buildSubHeader('演示：根据父容器宽度决定列数'),
          Container(
            width: double.infinity,
            height: 400,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.purple, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text('父容器宽度：自适应'),
                const SizedBox(height: 20),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // 根据父容器宽度决定列数
                      int columnCount;
                      if (constraints.maxWidth > 600) {
                        columnCount = 3;
                      } else if (constraints.maxWidth > 400) {
                        columnCount = 2;
                      } else {
                        columnCount = 1;
                      }
                      
                      return GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columnCount,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 2,
                        ),
                        itemCount: 12,
                        itemBuilder: (context, index) {
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.purple[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                'Item $index',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _buildDescription('尝试调整窗口大小，会自动切换列数：'),
                _buildDescription('- 宽屏幕：3列'),
                _buildDescription('- 中等屏幕：2列'),
                _buildDescription('- 窄屏幕：1列'),
              ],
            ),
          ),
          
          const SizedBox(height: 30),
          _buildSubHeader('为什么不直接用 MediaQuery？'),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.teal[100],
              border: Border.all(color: Colors.teal[700] ?? Colors.teal, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '核心区别：',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                _buildDescription('• MediaQuery 拿到的是整个屏幕的大小'),
                _buildDescription('• LayoutBuilder 拿到的是父组件传给你的 Constraints'),
                const SizedBox(height: 12),
                _buildDescription('场景示例：如果你的组件是在一个很小的 Drawer（抽屉菜单）里，你需要的肯定是 LayoutBuilder 提供的约束，而不是屏幕宽度。'),
              ],
            ),
          ),
          
          const SizedBox(height: 30),
          _buildSubHeader('Flutter 布局金律'),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.deepPurple[100],
              border: Border.all(color: Colors.deepPurple, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(16.0),
            child: const Text(
              '"Constraints go down. Sizes go up. Parent sets position."',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          _buildDescription('约束向下传递，尺寸向上传递，父组件决定位置。'),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// 辅助方法
Widget _buildSectionHeader(String title) {
  return Text(
    title,
    style: const TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: Colors.deepPurple,
    ),
  );
}

Widget _buildSubHeader(String title) {
  return Text(
    title,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: Colors.blue,
    ),
  );
}

Widget _buildDescription(String description) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4.0),
    child: Text(
      description,
      style: TextStyle(
        fontSize: 14,
        color: Colors.grey[700],
      ),
    ),
  );
}