import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // [1.3] ตรวจสอบว่ามีฐานข้อมูลหรือยัง ถ้ายังให้สร้างใหม่
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('election_watch.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // [1.4] สร้างไฟล์และตาราง SQLite ใหม่
    return await openDatabase(
      path, 
      version: 1, 
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    // สร้างตาราง polling_station
    await db.execute('''
      CREATE TABLE polling_station (
        station_id INTEGER PRIMARY KEY,
        station_name TEXT,
        zone TEXT,
        province TEXT
      )
    ''');

    // สร้างตาราง violation_type
    await db.execute('''
      CREATE TABLE violation_type (
        type_id INTEGER PRIMARY KEY,
        type_name TEXT,
        severity TEXT
      )
    ''');

    // สร้างตาราง incident_report
    await db.execute('''
      CREATE TABLE incident_report (
        report_id INTEGER PRIMARY KEY AUTOINCREMENT,
        station_id INTEGER,
        type_id INTEGER,
        reporter_name TEXT,
        description TEXT,
        evidence_photo TEXT,
        timestamp TEXT,
        ai_result TEXT,
        ai_confidence REAL,
        FOREIGN KEY (station_id) REFERENCES polling_station (station_id),
        FOREIGN KEY (type_id) REFERENCES violation_type (type_id)
      )
    ''');

    // [1.5] แทรกข้อมูลตั้งต้นลง Database อัตโนมัติเมื่อสร้างฐานข้อมูลใหม่
    await _insertInitialData(db);
  }

  Future _insertInitialData(Database db) async {
    // ข้อมูลตัวอย่าง polling_station
    final stations = [
      {'station_id': 101, 'station_name': 'โรงเรียนวัดพระมหาธาตุ', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 102, 'station_name': 'เต็นท์หน้าตลาดท่าวัง', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 103, 'station_name': 'ศาลากลางหมู่บ้านคีรีวง', 'zone': 'เขต 2', 'province': 'นครศรีธรรมราช'},
      {'station_id': 104, 'station_name': 'หอประชุมอำเภอทุ่งสง', 'zone': 'เขต 3', 'province': 'นครศรีธรรมราช'},
    ];
    for (var s in stations) {
      await db.insert('polling_station', s);
    }

    // ข้อมูลตัวอย่าง violation_type
    final violations = [
      {'type_id': 1, 'type_name': 'ซื้อสิทธิ์ขายเสียง (Buying Votes)', 'severity': 'High'},
      {'type_id': 2, 'type_name': 'ขนคนไปลงคะแนน (Transportation)', 'severity': 'High'},
      {'type_id': 3, 'type_name': 'หาเสียงเกินเวลา (Overtime Campaign)', 'severity': 'Medium'},
      {'type_id': 4, 'type_name': 'ทำลายป้ายหาเสียง (Vandalism)', 'severity': 'Low'},
      {'type_id': 5, 'type_name': 'เจ้าหน้าที่วางตัวไม่เป็นกลาง (Bias Official)', 'severity': 'High'},
    ];
    for (var v in violations) {
      await db.insert('violation_type', v);
    }
  }

  // ==========================================
  // --- ส่วนที่ 1: สำหรับหน้า Home (Dashboard) ---
  // ==========================================

  // [1.6] Query นับจำนวน "การแจ้งเหตุทั้งหมดแบบ Offline"
  Future<int> getTotalIncidents() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM incident_report');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // [1.7] Query หา "3 อันดับหน่วยเลือกตั้ง" ที่ถูกร้องเรียนมากที่สุด
  Future<List<Map<String, dynamic>>> getTop3Stations() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT p.station_name, COUNT(i.report_id) as incident_count
      FROM incident_report i
      JOIN polling_station p ON i.station_id = p.station_id
      GROUP BY i.station_id
      ORDER BY incident_count DESC
      LIMIT 3
    ''');
  }

  // ==========================================
  // --- ส่วนที่ 2: สำหรับหน้า Report Incident ---
  // ==========================================

  // [2.2] ดึงข้อมูลหน่วยเลือกตั้งสำหรับ Dropdown
  Future<List<Map<String, dynamic>>> getStations() async {
    final db = await instance.database;
    return await db.query('polling_station');
  }

  // [2.2] ดึงข้อมูลประเภทความผิดสำหรับ Dropdown
  Future<List<Map<String, dynamic>>> getViolationTypes() async {
    final db = await instance.database;
    return await db.query('violation_type');
  }

  // [2.6] บันทึกการแจ้งเหตุลง SQLite (Offline) โดยเก็บข้อมูลครบทุกฟิลด์
  Future<int> insertIncident(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('incident_report', row);
  }

  // ==========================================
  // --- ส่วนที่ 3: สำหรับหน้า Edit Station ---
  // ==========================================

  // [3.3] Query ตรวจสอบว่า "ชื่อหน่วยที่แก้ใหม่" ไปซ้ำกับหน่วยอื่นที่มีอยู่แล้วหรือไม่ (ไม่นับรหัสตัวเอง)
  Future<bool> isStationNameDuplicate(int currentId, String newName) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM polling_station WHERE station_name = ? AND station_id != ?',
      [newName, currentId]
    );
    int count = Sqflite.firstIntValue(result) ?? 0;
    return count > 0;
  }

  // [3.5] Query ตรวจสอบในตาราง incident_report ว่าหน่วยเลือกตั้งนี้ "มีจำนวนเรื่องร้องเรียนกี่เรื่อง"
  Future<int> countIncidentsForStation(int stationId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM incident_report WHERE station_id = ?',
      [stationId]
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // [3.7] ทำการบันทึกข้อมูล (SQL UPDATE) ลงตาราง polling_station ในเครื่อง
  Future<int> updateStation(int id, Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.update(
      'polling_station', 
      row, 
      where: 'station_id = ?', 
      whereArgs: [id]
    );
  }

  // ==========================================
  // --- ส่วนที่ 4: สำหรับหน้า Incident List ---
  // ==========================================

  // [4.1, 4.2, 4.3] Query ดึงรายการแจ้งเหตุทั้งหมด พร้อม JOIN เพื่อดึง "ชื่อหน่วย" และ "ชื่อความผิด"
  Future<List<Map<String, dynamic>>> getAllIncidents() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT 
        i.report_id, 
        i.reporter_name, 
        i.description, 
        i.evidence_photo, 
        i.timestamp,
        p.station_name, 
        v.type_name
      FROM incident_report i
      LEFT JOIN polling_station p ON i.station_id = p.station_id
      LEFT JOIN violation_type v ON i.type_id = v.type_id
      ORDER BY i.timestamp DESC
    ''');
  }

  // [4.7] ส่งคำสั่งลบข้อมูล (DELETE) ออกจากตาราง incident_report
  Future<int> deleteIncident(int id) async {
    final db = await instance.database;
    return await db.delete(
      'incident_report', 
      where: 'report_id = ?', 
      whereArgs: [id]
    );
  }

  // ==========================================
  // --- ส่วนที่ 5: สำหรับหน้า Search & Filter ---
  // ==========================================

  // [5.2, 5.3, 5.5, 5.7] ฟังก์ชันค้นหาแบบผสม (Text + Dropdown Severity)
  Future<List<Map<String, dynamic>>> searchIncidents(String keyword, String severity) async {
    final db = await instance.database;
    
    // คำสั่ง SQL พื้นฐาน (JOIN ตาราง)
    String query = '''
      SELECT 
        i.report_id, 
        i.reporter_name, 
        i.description, 
        i.timestamp,
        p.station_name, 
        v.type_name,
        v.severity
      FROM incident_report i
      LEFT JOIN polling_station p ON i.station_id = p.station_id
      LEFT JOIN violation_type v ON i.type_id = v.type_id
      WHERE 1=1
    ''';
    
    List<dynamic> args = [];

    // [5.2, 5.3] ตรวจสอบเงื่อนไข Textbox: ค้นหาแบบบางส่วน (LIKE) จาก "ชื่อผู้แจ้ง" หรือ "รายละเอียด"
    if (keyword.isNotEmpty) {
      query += ' AND (i.reporter_name LIKE ? OR i.description LIKE ?)';
      args.add('%$keyword%');
      args.add('%$keyword%');
    }

    // [5.4, 5.5] ตรวจสอบเงื่อนไข Dropdown: กรองตามความรุนแรง
    if (severity != 'All') {
      query += ' AND v.severity = ?';
      args.add(severity);
    }

    // เรียงลำดับจากใหม่ไปเก่า
    query += ' ORDER BY i.timestamp DESC';

    return await db.rawQuery(query, args);
  }
}