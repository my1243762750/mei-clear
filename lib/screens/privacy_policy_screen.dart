import 'package:flutter/material.dart';
import 'package:clear_video/theme/mei_colors.dart';
import 'package:clear_video/theme/mei_spacing.dart';
import 'package:clear_video/theme/mei_typography.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('隐私政策')),
      body: ListView(
        padding: const EdgeInsets.all(MeiSpacing.xl),
        children: [
          Text('清影 隐私政策', style: MeiTextStyle.h3.copyWith(color: MeiLight.textPrimary)),
          const SizedBox(height: MeiSpacing.sm),
          Text('更新日期：2026 年 6 月 1 日', style: MeiTextStyle.sm.copyWith(color: MeiLight.textTertiary)),
          const Divider(height: MeiSpacing.unit8),
          _section('1. 信息收集',
              '清影不会收集、存储或上传任何个人身份信息。所有视频处理仅在您设备本地完成。'),
          _section('2. 网络访问',
              '应用需要网络权限用于访问您提供的短视频链接，以及下载无水印视频文件。我们不会记录或分析您的网络请求。'),
          _section('3. 存储权限',
              '应用需要存储权限用于保存下载的视频文件到您的设备。所有文件仅存储在本地，不会上传至任何服务器。'),
          _section('4. 第三方服务',
              '本应用不使用任何第三方分析服务、广告SDK或数据收集框架。'),
          _section('5. 数据安全',
              '由于所有处理均在设备本地完成，您的数据不会离开您的设备。我们不维护任何服务器端基础设施。'),
          _section('6. 隐私政策更新',
              '我们可能会不时更新本隐私政策。更新后的政策将在应用内公布。'),
          _section('7. 联系我们',
              '如有任何疑问，请通过应用内反馈功能联系我们。'),
        ],
      ),
    );
  }

  Widget _section(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MeiSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.bold, color: MeiLight.textPrimary)),
          const SizedBox(height: MeiSpacing.unit1_5),
          Text(body, style: MeiTextStyle.sm.copyWith(height: 1.5, color: MeiLight.textSecondary)),
        ],
      ),
    );
  }
}
