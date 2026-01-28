import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter 约束组件演示',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ConstraintWidgetsDemo(),
    );
  }
}

class ConstraintWidgetsDemo extends StatelessWidget {
  const ConstraintWidgetsDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Flutter 约束组件演示'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Container 组件
            _buildSectionHeader('1. Container - 基础容器组件'),
            _buildDescription('最基础的约束容器，可设置宽高、边距、装饰等'),
            Container(
              width: 200,
              height: 100,
              padding: const EdgeInsets.all(16.0),
              margin: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: Colors.blue[100],
                border: Border.all(color: Colors.blue, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('Container 示例'),
            ),
            
            // SizedBox 组件
            _buildSectionHeader('2. SizedBox - 固定大小容器'),
            _buildDescription('创建固定大小的容器，可指定宽高'),
            SizedBox(
              width: 150,
              height: 80,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.green[100]),
                child: const Center(child: Text('SizedBox 示例')),
              ),
            ),
            
            // ConstrainedBox 组件
            _buildSectionHeader('3. ConstrainedBox - 通用约束容器'),
            _buildDescription('为子组件添加最小/最大宽度和高度约束'),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 100,
                minHeight: 60,
                maxWidth: 200,
                maxHeight: 100,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.yellow[100]),
                child: const Center(child: Text('ConstrainedBox 示例')),
              ),
            ),
            
            // UnconstrainedBox 组件
            _buildSectionHeader('4. UnconstrainedBox - 解除约束容器'),
            _buildDescription('解除父组件的约束，允许子组件自由大小'),
            Container(
              width: 150,
              height: 80,
              color: Colors.grey[200],
              child: UnconstrainedBox(
                child: SizedBox(
                  width: 200,
                  height: 100,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.red[100]),
                    child: const Center(child: Text('UnconstrainedBox 示例')),
                  ),
                ),
              ),
            ),
            
            // AspectRatio 组件
            _buildSectionHeader('5. AspectRatio - 宽高比容器'),
            _buildDescription('保持特定宽高比的容器'),
            AspectRatio(
              aspectRatio: 16 / 9,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.purple[100]),
                child: const Center(child: Text('AspectRatio 16:9 示例')),
              ),
            ),
            
            // LimitedBox 组件
            _buildSectionHeader('6. LimitedBox - 有限制容器'),
            _buildDescription('当没有约束时提供默认约束，否则使用父约束'),
            LimitedBox(
              maxWidth: 200,
              maxHeight: 100,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.orange[100]),
                child: const Center(child: Text('LimitedBox 示例')),
              ),
            ),
            
            // FittedBox 组件
            _buildSectionHeader('7. FittedBox - 适应容器'),
            _buildDescription('根据 fit 属性调整子组件大小以适应容器'),
            Container(
              width: 150,
              height: 80,
              color: Colors.grey[200],
              child: FittedBox(
                fit: BoxFit.contain,
                child: const Text(
                  'FittedBox 示例：这是一个很长的文本',
                  style: TextStyle(fontSize: 24),
                ),
              ),
            ),
            
            // Align 组件
            _buildSectionHeader('8. Align - 对齐组件'),
            _buildDescription('控制子组件在父容器中的对齐方式'),
            Container(
              width: 200,
              height: 100,
              color: Colors.grey[200],
              child: Align(
                alignment: Alignment.bottomRight,
                child: const Text('Align 示例'),
              ),
            ),
            
            // Center 组件
            _buildSectionHeader('9. Center - 居中组件'),
            _buildDescription('将子组件居中显示'),
            Container(
              width: 200,
              height: 100,
              color: Colors.grey[200],
              child: const Center(
                child: Text('Center 示例'),
              ),
            ),
            
            // Padding 组件
            _buildSectionHeader('10. Padding - 内边距组件'),
            _buildDescription('为子组件添加内边距'),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.teal[100]),
                child: const Text('Padding 示例'),
              ),
            ),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20.0, bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.deepPurple,
        ),
      ),
    );
  }

  Widget _buildDescription(String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        description,
        style: TextStyle(
          fontSize: 14,
          color: Colors.grey[700],
        ),
      ),
    );
  }
}
