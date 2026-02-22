import 'dart:io';
import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class IncidentListScreen extends StatefulWidget {
  @override
  _IncidentListScreenState createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  List<Map<String, dynamic>> _incidents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadIncidents();
  }

  // [4.1] ดึงรายการแจ้งเหตุทั้งหมดมาเก็บในตัวแปร List
  Future<void> _loadIncidents() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAllIncidents();
    setState(() {
      _incidents = data;
      _isLoading = false;
    });
  }

  // [4.6, 4.7, 4.8] ฟังก์ชันแสดง Dialog ยืนยันและทำการลบข้อมูล
  void _confirmDelete(int reportId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ยืนยันการลบข้อมูล', style: TextStyle(color: Colors.red)),
        content: Text('คุณแน่ใจหรือไม่ว่าต้องการลบรายการแจ้งเหตุนี้? ข้อมูลจะถูกลบอย่างถาวร'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx), // ปิด Dialog โดยไม่ทำอะไร
            child: Text('ยกเลิก', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx); // ปิด Dialog ก่อน
              
              // [4.7] ทำการส่งคำสั่งลบข้อมูลลง SQLite
              await DatabaseHelper.instance.deleteIncident(reportId);
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('ลบข้อมูลสำเร็จ'), backgroundColor: Colors.red),
              );

              // [4.8] โหลดข้อมูลใหม่ (State Refresh) ทำให้รายการที่ลบหายไปทันทีโดยไม่ต้องเปิดหน้าใหม่
              _loadIncidents();
            },
            child: Text('ลบข้อมูล'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('รายการแจ้งเหตุส่วนตัว')),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _incidents.isEmpty
              ? Center(child: Text('ยังไม่มีข้อมูลการแจ้งเหตุ'))
              : ListView.builder(
                  itemCount: _incidents.length,
                  itemBuilder: (context, index) {
                    final item = _incidents[index];
                    
                    // เช็คว่ามีรูปภาพหรือไม่
                    final imagePath = item['evidence_photo'];
                    Widget thumbnail;
                    
                    // [4.4] ดึงภาพ Thumbnail จาก Path ในเครื่องมาแสดง
                    if (imagePath != null && imagePath.isNotEmpty && imagePath != 'OFFLINE_ONLY') {
                      thumbnail = Image.file(
                        File(imagePath),
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      );
                    } else {
                      thumbnail = Container(
                        width: 60,
                        height: 60,
                        color: Colors.grey[300],
                        child: Icon(Icons.image_not_supported, color: Colors.grey),
                      );
                    }

                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: thumbnail,
                        ),
                        // [4.3] แสดงชื่อประเภทความผิด (ไม่ใช่ ID)
                        title: Text(
                          item['type_name'] ?? 'ไม่ระบุประเภท', 
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red[700])
                        ),
                        // [4.2] แสดงชื่อหน่วยเลือกตั้ง (ไม่ใช่ ID)
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 4),
                            Text('📍 ${item['station_name'] ?? 'ไม่ระบุหน่วย'}'),
                            Text('ผู้แจ้ง: ${item['reporter_name']}', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        // [4.5] ปุ่มไอคอน สั่งลบข้อมูลแจ้งเหตุ
                        trailing: IconButton(
                          icon: Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _confirmDelete(item['report_id']),
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
    );
  }
}