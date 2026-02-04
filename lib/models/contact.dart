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
  return [
    Contact(name: '张三', phoneNumber: '13800138001'),
    Contact(name: '李四', phoneNumber: '13800138002'),
    Contact(name: '王五', phoneNumber: '13800138003'),
    Contact(name: '赵六', phoneNumber: '13800138004'),
    Contact(name: '钱七', phoneNumber: '13800138005'),
    Contact(name: '孙八', phoneNumber: '13800138006'),
    Contact(name: '周九', phoneNumber: '13800138007'),
    Contact(name: '吴十', phoneNumber: '13800138008'),
    Contact(name: '郑一', phoneNumber: '13800138009'),
    Contact(name: '王二', phoneNumber: '13800138010'),
    Contact(name: '陈三', phoneNumber: '13800138011'),
    Contact(name: '林四', phoneNumber: '13800138012'),
    Contact(name: '黄五', phoneNumber: '13800138013'),
    Contact(name: '杨六', phoneNumber: '13800138014'),
    Contact(name: '马七', phoneNumber: '13800138015'),
    Contact(name: '朱八', phoneNumber: '13800138016'),
    Contact(name: '胡九', phoneNumber: '13800138017'),
    Contact(name: '郭十', phoneNumber: '13800138018'),
    Contact(name: '何一', phoneNumber: '13800138019'),
    Contact(name: '高二', phoneNumber: '13800138020'),
    Contact(name: '罗三', phoneNumber: '13800138021'),
    Contact(name: '梁四', phoneNumber: '13800138022'),
    Contact(name: '谢五', phoneNumber: '13800138023'),
    Contact(name: '宋六', phoneNumber: '13800138024'),
    Contact(name: '唐七', phoneNumber: '13800138025'),
    Contact(name: '许八', phoneNumber: '13800138026'),
    Contact(name: '韩九', phoneNumber: '13800138027'),
    Contact(name: '冯十', phoneNumber: '13800138028'),
    Contact(name: '曹一', phoneNumber: '13800138029'),
    Contact(name: '彭二', phoneNumber: '13800138030'),
  ];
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
      // 为了演示，我们手动分配一些字母
      final chineseFirstLetters = ['Z', 'L', 'W', 'C', 'H', 'Y', 'M', 'G', 'F', 'X'];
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
