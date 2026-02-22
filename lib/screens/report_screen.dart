import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../helpers/database_helper.dart';
import 'package:intl/intl.dart';

class ReportScreen extends StatefulWidget {
  @override
  _ReportScreenState createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _reporterNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  
  int? _selectedStationId;
  int? _selectedTypeId;
  
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  List<Map<String, dynamic>> _stations = [];
  List<Map<String, dynamic>> _violationTypes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDropdownData();
  }

  Future<void> _loadDropdownData() async {
    final stations = await DatabaseHelper.instance.getStations();
    final types = await DatabaseHelper.instance.getViolationTypes();
    
    setState(() {
      _stations = stations;
      _violationTypes = types;
      _isLoading = false;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _submitReport() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedStationId == null || _selectedTypeId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('กรุณาเลือกหน่วยเลือกตั้งและประเภทความผิด')),
        );
        return;
      }

      final timestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
      
      final offlineData = {
        'station_id': _selectedStationId,
        'type_id': _selectedTypeId,
        'reporter_name': _reporterNameController.text,
        'description': _descriptionController.text,
        'evidence_photo': _imageFile?.path, 
        'timestamp': timestamp,
        'ai_result': null,
        'ai_confidence': null,
      };

      try {
        await DatabaseHelper.instance.insertIncident(offlineData);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('บันทึกข้อมูลแจ้งเหตุสำเร็จ (Offline)')),
        );
        
        Navigator.pop(context);

      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาดในการบันทึกข้อมูล: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('แจ้งเหตุด่วน')),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _reporterNameController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey[50],
                        labelText: 'ชื่อผู้แจ้งเหตุ',
                        border: UnderlineInputBorder(),
                      ),
                      validator: (value) => value!.isEmpty ? 'กรุณากรอกชื่อผู้แจ้ง' : null,
                    ),
                    SizedBox(height: 16),

                    DropdownButtonFormField<int>(
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey[50],
                        labelText: 'หน่วยเลือกตั้ง',
                        border: UnderlineInputBorder(),
                      ),
                      value: _selectedStationId,
                      items: _stations.map((s) {
                        return DropdownMenuItem<int>(
                          value: s['station_id'],
                          child: Text('${s['station_name']} (${s['zone']})'),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedStationId = val),
                    ),
                    SizedBox(height: 16),

                    DropdownButtonFormField<int>(
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey[50],
                        labelText: 'ประเภทความผิด',
                        border: UnderlineInputBorder(),
                      ),
                      value: _selectedTypeId,
                      items: _violationTypes.map((t) {
                        return DropdownMenuItem<int>(
                          value: t['type_id'],
                          child: Text('${t['type_name']}'),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedTypeId = val),
                    ),
                    SizedBox(height: 16),

                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey[50],
                        labelText: 'รายละเอียดเพิ่มเติม',
                        border: UnderlineInputBorder(),
                      ),
                      validator: (value) => value!.isEmpty ? 'กรุณากรอกรายละเอียด' : null,
                    ),
                    SizedBox(height: 16),

                    _imageFile != null
                        ? Image.file(_imageFile!, height: 200, fit: BoxFit.cover)
                        : Container(
                            height: 200,
                            color: Colors.grey[200],
                            child: Center(child: Icon(Icons.image, size: 50, color: Colors.grey)),
                          ),
                    SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          icon: Icon(Icons.camera_alt),
                          label: Text('ถ่ายรูป'),
                          onPressed: () => _pickImage(ImageSource.camera),
                        ),
                        ElevatedButton.icon(
                          icon: Icon(Icons.photo_library),
                          label: Text('คลังภาพ'),
                          onPressed: () => _pickImage(ImageSource.gallery),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size.fromHeight(52),
                        padding: EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.indigo.shade800,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _submitReport,
                      child: Text('บันทึกการแจ้งเหตุ', style: TextStyle(fontSize: 18)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}