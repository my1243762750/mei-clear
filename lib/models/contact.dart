class Contact {
  final String name;
  final String phoneNumber;
  final String? avatar;
  
  Contact({
    required this.name,
    required this.phoneNumber,
    this.avatar,
  });
}

// 生成模拟联系人数据
List<Contact> generateMockContacts() {
  final List<String> surnames = [
    '张', '李', '王', '赵', '钱', '孙', '周', '吴', '郑', '王',
    '陈', '林', '黄', '杨', '马', '朱', '胡', '郭', '何', '高',
    '罗', '梁', '谢', '宋', '唐', '许', '韩', '冯', '曹', '彭',
    '刘', '陈', '杨', '赵', '黄', '周', '吴', '徐', '孙', '胡',
    '朱', '高', '林', '何', '郭', '马', '罗', '梁', '宋', '郑',
    '谢', '唐', '许', '韩', '冯', '曹', '彭', '曾', '肖', '田',
    '董', '袁', '潘', '于', '蒋', '蔡', '余', '杜', '叶', '程',
    '苏', '魏', '吕', '丁', '任', '沈', '姚', '卢', '姜', '崔'
  ];
  
  final List<String> names = [
    '伟', '芳', '娜', '敏', '静', '丽', '强', '磊', '军', '洋',
    '勇', '艳', '杰', '娟', '涛', '明', '超', '秀英', '霞', '平',
    '刚', '桂英', '平', '红', '荣', '玉', '华', '洁', '梅', '芳',
    '辉', '莉', '燕', '鹏', '华', '飞', '勇', '军', '杰', '敏',
    '静', '丽', '强', '磊', '军', '洋', '勇', '艳', '杰', '娟',
    '涛', '明', '超', '秀英', '霞', '平', '刚', '桂英', '平', '红'
  ];
  
  final List<Contact> contacts = [];
  
  // 生成5000个联系人，确保从A到Z每个字母都有
  final allLetters = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 
    'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 
    'U', 'V', 'W', 'X', 'Y', 'Z'
  ];
  
  // 为每个字母生成约192个联系人，确保覆盖所有字母
  for (int letterIndex = 0; letterIndex < allLetters.length; letterIndex++) {
    for (int i = 0; i < 192; i++) {
      final totalIndex = letterIndex * 192 + i;
      if (totalIndex >= 5000) break;
      
      final surname = surnames[totalIndex % surnames.length];
      final name = names[totalIndex % names.length];
      final fullName = '$surname$name${totalIndex % 100}'; // 添加数字后缀避免重复
      final phoneNumber = '13800${(totalIndex + 13800).toString().padLeft(6, '0')}';
      
      contacts.add(Contact(
        name: fullName,
        phoneNumber: phoneNumber,
      ));
    }
  }
  
  // 补齐剩余的联系人（5000 - 26*192 = 5000-4992=8）
  for (int i = 4992; i < 5000; i++) {
    final surname = surnames[i % surnames.length];
    final name = names[i % names.length];
    final fullName = '$surname$name${i % 100}';
    final phoneNumber = '13800${(i + 13800).toString().padLeft(6, '0')}';
    
    contacts.add(Contact(
      name: fullName,
      phoneNumber: phoneNumber,
    ));
  }
  
  return contacts;
}

// 按字母分组联系人
Map<String, List<Contact>> groupContactsByLetter(List<Contact> contacts) {
  final Map<String, List<Contact>> groupedContacts = {};
  
  for (var contact in contacts) {
    // 获取姓名首字母
    String firstLetter = contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '#';
    
    // 检查是否是中文字符
    if (RegExp(r'[\u4e00-\u9fa5]').hasMatch(firstLetter)) {
      // 这里简化处理，实际项目中需要使用汉字转拼音库
      // 为了演示，使用所有26个字母
      final chineseFirstLetters = [
        'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 
        'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 
        'U', 'V', 'W', 'X', 'Y', 'Z'
      ];
      firstLetter = chineseFirstLetters[contact.name.hashCode % chineseFirstLetters.length];
    } else if (!RegExp(r'[A-Z]').hasMatch(firstLetter)) {
      // 非字母字符归为#
      firstLetter = '#';
    }
    
    if (!groupedContacts.containsKey(firstLetter)) {
      groupedContacts[firstLetter] = [];
    }
    groupedContacts[firstLetter]!.add(contact);
  }
  
  // 按字母排序
  final sortedKeys = groupedContacts.keys.toList()..sort((a, b) {
    if (a == '#') return 1;
    if (b == '#') return -1;
    return a.compareTo(b);
  });
  
  final sortedGroupedContacts = <String, List<Contact>>{};
  for (var key in sortedKeys) {
    sortedGroupedContacts[key] = groupedContacts[key]!..sort((a, b) => a.name.compareTo(b.name));
  }
  
  return sortedGroupedContacts;
}
