import 'dart:math';

class Contact {
  final String name;
  final String phoneNumber;
  final String tag; // 直接存储分组标签 (A-Z)
  final String? avatar;
  
  Contact({
    required this.name,
    required this.phoneNumber,
    required this.tag,
    this.avatar,
  });
}

class ContactDataWorker {
  /// 生成并处理数据的入口 (在后台线程运行)
  static Future<Map<String, dynamic>> prepareData(int count) async {
    // 1. 生成带有 Tag 的数据
    final contacts = _generateMockContacts(count);
    
    // 2. 分组
    final groupedContacts = <String, List<Contact>>{};
    for (var contact in contacts) {
      if (!groupedContacts.containsKey(contact.tag)) {
        groupedContacts[contact.tag] = [];
      }
      groupedContacts[contact.tag]!.add(contact);
    }
    
    // 3. 对分组 Key 排序 (A, B, C...)
    final alphabetList = groupedContacts.keys.toList()..sort();

    // 4. 对每个组内的联系人按名字排序
    for (var key in alphabetList) {
      groupedContacts[key]!.sort((a, b) => a.name.compareTo(b.name));
    }

    // 5. 扁平化 & 计算偏移量
    final List<dynamic> flatList = [];
    final Map<String, double> letterOffsets = {};
    
    // 【核心修改】为了启用 itemExtent 优化，Header 和 Item 高度必须一致！
    // 统一设置为 60.0
    const double headerHeight = 60.0; 
    const double itemHeight = 60.0;
    
    double currentScrollOffset = 0.0;

    for (var letter in alphabetList) {
      letterOffsets[letter] = currentScrollOffset;

      // Header
      flatList.add(letter); 
      currentScrollOffset += headerHeight;

      // Items
      final groupList = groupedContacts[letter]!;
      for (var contact in groupList) {
        flatList.add(contact); 
        currentScrollOffset += itemHeight;
      }
    }

    return {
      'flatList': flatList,
      'letterOffsets': letterOffsets,
      'alphabetList': alphabetList,
    };
  }

  // 生成模拟联系人数据
  static List<Contact> _generateMockContacts(int total) {
    // 完整的姓氏字典
    final Map<String, List<String>> surnameByPinyin = {
      'A': ['安', '敖', '艾'],
      'B': ['白', '包', '毕', '卞'],
      'C': ['蔡', '曹', '陈', '程', '崔', '常'],
      'D': ['戴', '邓', '丁', '董', '杜'],
      'E': ['鄂'],
      'F': ['范', '方', '冯', '傅', '费'],
      'G': ['高', '葛', '龚', '顾', '郭', '管'],
      'H': ['韩', '何', '贺', '洪', '侯', '胡', '黄'],
      'J': ['贾', '江', '蒋', '金', '姜'],
      'K': ['康', '柯', '孔', '匡'],
      'L': ['雷', '黎', '李', '连', '梁', '林', '刘', '陆', '罗', '吕'],
      'M': ['马', '毛', '梅', '孟', '莫', '穆'],
      'N': ['倪', '宁', '牛', '聂'],
      'O': ['欧', '欧阳'],
      'P': ['潘', '裴', '彭', '平', '蒲'],
      'Q': ['齐', '钱', '秦', '邱', '曲'],
      'R': ['冉', '任', '阮', '容'],
      'S': ['桑', '沙', '沈', '施', '石', '史', '宋', '苏', '孙'],
      'T': ['谭', '汤', '唐', '陶', '田', '童'],
      'W': ['万', '汪', '王', '韦', '魏', '吴', '伍', '武'],
      'X': ['夏', '向', '谢', '辛', '徐', '许', '薛', '萧'],
      'Y': ['严', '杨', '姚', '叶', '尹', '应', '于', '余', '袁'],
      'Z': ['曾', '张', '赵', '郑', '钟', '周', '朱', '庄', '卓', '邹']
    };
    
    final List<String> names = ['伟', '芳', '娜', '敏', '静', '丽', '强', '磊', '军', '洋', '勇', '艳', '杰', '娟', '涛', '明', '超', '秀英', '霞', '平'];
    
    final List<Contact> contacts = [];
    final random = Random();
    final pinyinKeys = surnameByPinyin.keys.toList();

    // 1. 保证每个字母至少有一个人
    for (var key in pinyinKeys) {
       final surnames = surnameByPinyin[key]!;
       contacts.add(Contact(
         tag: key,
         name: '${surnames[0]}${names[0]}',
         phoneNumber: '1380000${random.nextInt(9999)}',
       ));
    }

    // 2. 生成剩余数据
    for (int i = 0; i < total - pinyinKeys.length; i++) {
      String key = pinyinKeys[random.nextInt(pinyinKeys.length)];
      List<String> surnames = surnameByPinyin[key]!;
      String surname = surnames[random.nextInt(surnames.length)];
      String name = names[random.nextInt(names.length)];
      
      contacts.add(Contact(
        tag: key,
        name: '$surname$name$i', 
        phoneNumber: '138${(1000000 + i).toString().padLeft(7, '0')}',
      ));
    }
    
    return contacts;
  }
}