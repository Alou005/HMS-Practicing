import 'package:flutter/material.dart';

import 'exercises_admin.dart';
import 'members_admin.dart';
import 'report_admin.dart';
import 'schedule_admin.dart';
import 'settings_admin.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Panel'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: '🎬 ຄລິບຝຶກ'),
              Tab(text: '📅 ຕາຕະລາງ'),
              Tab(text: '👥 ສະມາຊິກ'),
              Tab(text: '📊 ລາຍງານ'),
              Tab(text: '⚙️ ຕັ້ງຄ່າວົງ'),
            ],
          ),
        ),
        body: const TabBarView(children: [
          ExercisesAdmin(),
          ScheduleAdmin(),
          MembersAdmin(),
          ReportAdmin(),
          SettingsAdmin(),
        ]),
      ),
    );
  }
}
