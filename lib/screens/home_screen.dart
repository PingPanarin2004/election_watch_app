import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

// นำเข้าหน้าจอทั้ง 4 หน้าที่เราสร้างเสร็จแล้ว
import 'report_screen.dart';
import 'edit_station_screen.dart';
import 'incident_list_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _totalIncidents = 0;
  List<Map<String, dynamic>> _topStations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  // ดึงข้อมูลจาก DatabaseHelper เพื่อมาโชว์บน Dashboard
  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    
    // เรียกใช้งานฟังก์ชันที่สร้างไว้ใน DatabaseHelper
    final total = await DatabaseHelper.instance.getTotalIncidents();
    final top3 = await DatabaseHelper.instance.getTop3Stations();
    
    setState(() {
      _totalIncidents = total;
      _topStations = top3;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Election Watch - Dashboard'),
      ),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Status Card: เพิ่มมิติและไอคอนเบลอไว้ด้านหลัง
                Card(
                  color: Colors.white,
                  elevation: 2,
                  shadowColor: Colors.black.withOpacity(0.05),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: SizedBox(
                    height: 120,
                    child: Stack(
                      children: [
                        Positioned(
                          right: -10,
                          top: -10,
                          child: Icon(Icons.bar_chart, size: 140, color: Colors.blueGrey.shade900.withOpacity(0.06)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('ภาพรวมการตรวจสอบ', style: TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.w600)),
                              SizedBox(height: 8),
                              Text('$_totalIncidents', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 20),
                
                // [1.8] แสดง 3 อันดับหน่วยเลือกตั้งที่ถูกร้องเรียน
                Text('3 อันดับหน่วยเลือกตั้งที่ถูกร้องเรียนสูงสุด', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                SizedBox(height: 10),
                ..._topStations.map((station) => Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.warning, color: Colors.blueGrey.shade800),
                      title: Text(station['station_name'], style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                      trailing: Text('${station['incident_count']} เรื่อง', style: TextStyle(color: Colors.blueGrey.shade800, fontWeight: FontWeight.w600, fontSize: 16)),
                    ),
                    Divider(height: 1, indent: 70),
                  ],
                )).toList(),
                
                if (_topStations.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('ยังไม่มีข้อมูลการร้องเรียนในระบบ', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                  ),

                Spacer(),
                Divider(height: 32, thickness: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text('เมนูการใช้งาน', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                ),
                // [1.1] เมนูเชื่อมโยงไปยังหน้าอื่นๆ ทั้ง 4 หน้า (Interactive Tiles)
                Expanded(
                  flex: 2,
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.05,
                    children: [
                      // ปุ่มที่ 1: แจ้งเหตุด่วน
                      _buildMenuButton('แจ้งเหตุด่วน', Icons.add_alert, Colors.orange, () {
                         Navigator.push(
                           context, 
                           MaterialPageRoute(builder: (_) => ReportScreen())
                         ).then((_) => _loadDashboardData()); 
                      }),
                      
                      // ปุ่มที่ 2: แก้ไขหน่วยฯ
                      _buildMenuButton('แก้ไขหน่วยฯ', Icons.edit_location_alt, Colors.green, () {
                         Navigator.push(
                           context, 
                           MaterialPageRoute(builder: (_) => EditStationScreen())
                         ).then((_) => _loadDashboardData());
                      }),
                      
                      // ปุ่มที่ 3: รายการแจ้งเหตุ
                      _buildMenuButton('รายการแจ้งเหตุ', Icons.list_alt, Colors.blue, () {
                         Navigator.push(
                           context, 
                           MaterialPageRoute(builder: (_) => IncidentListScreen())
                         ).then((_) => _loadDashboardData()); 
                      }),
                      
                      // ปุ่มที่ 4: ค้นหาข้อมูล
                      _buildMenuButton('ค้นหาข้อมูล', Icons.search, Colors.purple, () {
                         Navigator.push(
                           context, 
                           MaterialPageRoute(builder: (_) => SearchScreen())
                         ); 
                      }),
                    ],
                  ),
                )
              ],
            ),
          ),
    );
  }

  // Widget สำหรับสร้างปุ่มเมนู
  Widget _buildMenuButton(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}