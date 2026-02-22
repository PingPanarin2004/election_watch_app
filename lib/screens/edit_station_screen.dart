import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class EditStationScreen extends StatefulWidget {
  @override
  _EditStationScreenState createState() => _EditStationScreenState();
}

class _EditStationScreenState extends State<EditStationScreen> {
  List<Map<String, dynamic>> _stations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    setState(() => _isLoading = true);
    final stations = await DatabaseHelper.instance.getStations();
    setState(() {
      _stations = stations;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('รายชื่อหน่วยเลือกตั้ง (Edit)')),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _stations.length,
              itemBuilder: (context, index) {
                final station = _stations[index];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: Icon(Icons.how_to_vote, color: Colors.blue),
                    ),
                    title: Text(station['station_name'], style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('เขต: ${station['zone']} | จ.${station['province']}'),
                    trailing: Icon(Icons.edit, color: Colors.blue),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditStationFormScreen(stationData: station),
                        ),
                      );
                      _loadStations(); 
                    },
                  ),
                );
              },
            ),
    );
  }
}

class EditStationFormScreen extends StatefulWidget {
  final Map<String, dynamic> stationData;

  const EditStationFormScreen({Key? key, required this.stationData}) : super(key: key);

  @override
  _EditStationFormScreenState createState() => _EditStationFormScreenState();
}

class _EditStationFormScreenState extends State<EditStationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _zoneController;
  late TextEditingController _provinceController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.stationData['station_name']);
    _zoneController = TextEditingController(text: widget.stationData['zone']);
    _provinceController = TextEditingController(text: widget.stationData['province']);
  }

  Future<void> _saveData() async {
    if (_formKey.currentState!.validate()) {
      final newName = _nameController.text.trim();
      final currentId = widget.stationData['station_id'];

      final validPrefixes = ['โรงเรียน', 'วัด', 'เต็นท์', 'ศาลา', 'หอประชุม'];
      bool hasValidPrefix = validPrefixes.any((prefix) => newName.startsWith(prefix));
      
      if (!hasValidPrefix) {
        _showErrorDialog('รูปแบบชื่อผิด', 'ชื่อหน่วยต้องขึ้นต้นด้วย: โรงเรียน, วัด, เต็นท์, ศาลา หรือ หอประชุม เท่านั้น');
        return;
      }

      bool isDuplicate = await DatabaseHelper.instance.isStationNameDuplicate(currentId, newName);
      if (isDuplicate) {
        _showErrorDialog('ชื่อหน่วยซ้ำ', 'ชื่อหน่วยเลือกตั้ง "$newName" มีอยู่ในระบบแล้ว กรุณาใช้ชื่ออื่น');
        return;
      }

      int incidentCount = await DatabaseHelper.instance.countIncidentsForStation(currentId);

      if (incidentCount > 0) {
        _showConfirmDialog(currentId, incidentCount);
      } else {
        _performUpdate(currentId);
      }
    }
  }

  void _showErrorDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: TextStyle(color: Colors.red)),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('ตกลง'))
        ],
      ),
    );
  }

  void _showConfirmDialog(int stationId, int count) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ยืนยันการแก้ไขข้อมูล'),
        content: Text('หน่วยนี้มีประวัติร้องเรียน $count เรื่อง ยืนยันการแก้ไขข้อมูลหรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx), 
            child: Text('ยกเลิก', style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              _performUpdate(stationId);
            },
            child: Text('ยืนยัน'),
          ),
        ],
      ),
    );
  }

  Future<void> _performUpdate(int stationId) async {
    final updatedData = {
      'station_name': _nameController.text.trim(),
      'zone': _zoneController.text.trim(),
      'province': _provinceController.text.trim(),
    };

    await DatabaseHelper.instance.updateStation(stationId, updatedData);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('อัปเดตข้อมูลสำเร็จ', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green),
    );
    
    Navigator.pop(context); 
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('แก้ไขข้อมูลหน่วยเลือกตั้ง')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('รหัสหน่วย: ${widget.stationData['station_id']}', style: TextStyle(fontSize: 16, color: Colors.grey)),
              SizedBox(height: 16),
              
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'ชื่อสถานที่ (ต้องขึ้นต้นด้วย รร., วัด, ฯลฯ)', 
                  border: OutlineInputBorder()
                ),
                validator: (value) => value!.isEmpty ? 'กรุณากรอกชื่อสถานที่' : null,
              ),
              SizedBox(height: 16),

              TextFormField(
                controller: _zoneController,
                decoration: InputDecoration(labelText: 'เขตเลือกตั้ง', border: OutlineInputBorder()),
                validator: (value) => value!.isEmpty ? 'กรุณากรอกเขตเลือกตั้ง' : null,
              ),
              SizedBox(height: 16),

              TextFormField(
                controller: _provinceController,
                decoration: InputDecoration(labelText: 'จังหวัด', border: OutlineInputBorder()),
                validator: (value) => value!.isEmpty ? 'กรุณากรอกจังหวัด' : null,
              ),
              SizedBox(height: 24),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16), 
                  backgroundColor: Colors.green, 
                  foregroundColor: Colors.white
                ),
                onPressed: _saveData,
                child: Text('บันทึกการแก้ไข', style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}