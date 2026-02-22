import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class SearchScreen extends StatefulWidget {
  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedSeverity = 'All';
  final List<String> _severityOptions = ['All', 'High', 'Medium', 'Low'];

  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _performSearch();
  }

  Future<void> _performSearch() async {
    setState(() => _isLoading = true);

    final keyword = _searchController.text.trim();
    final results = await DatabaseHelper.instance
        .searchIncidents(keyword, _selectedSeverity);

    if (!mounted) return;

    setState(() {
      _searchResults = results;
      _isLoading = false;
    });
  }

  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ค้นหาข้อมูล (Search & Filter)'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            /// =======================
            /// ส่วนที่ 1: แผงค้นหา
            /// =======================
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// TextField ค้นหา
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        labelText:
                            'ค้นหาชื่อผู้แจ้ง หรือ รายละเอียด',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _performSearch();
                          },
                        ),
                      ),
                      onSubmitted: (_) => _performSearch(),
                    ),
                    SizedBox(height: 16),

                    /// ตัวกรองความรุนแรง
                    Text(
                      'ระดับความรุนแรง:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedSeverity,
                            decoration: InputDecoration(
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 10),
                              border: OutlineInputBorder(),
                            ),
                            items:
                                _severityOptions.map((String val) {
                              return DropdownMenuItem<String>(
                                value: val,
                                child: Text(
                                  val == 'All'
                                      ? 'ทั้งหมด (All)'
                                      : val,
                                ),
                              );
                            }).toList(),
                            onChanged: (newValue) {
                              setState(() {
                                _selectedSeverity = newValue!;
                              });
                              _performSearch();
                            },
                          ),
                        ),
                        SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _performSearch,
                          style:
                              ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple,
                            foregroundColor: Colors.white,
                          ),
                          child: Text('ค้นหา'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 16),

            /// =======================
            /// ส่วนที่ 2: แสดงผลลัพธ์
            /// =======================
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(),
                    )
                  : _searchResults.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off,
                                  size: 64,
                                  color: Colors.grey),
                              SizedBox(height: 16),
                              Text(
                                'No records found',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey,
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),
                              Text(
                                'ไม่พบข้อมูลการแจ้งเหตุที่ตรงกับเงื่อนไข',
                                style: TextStyle(
                                    color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount:
                              _searchResults.length,
                          itemBuilder:
                              (context, index) {
                            final item =
                                _searchResults[index];
                            final severity =
                                item['severity'] ??
                                    'Unknown';

                            return Card(
                              margin:
                                  EdgeInsets.only(
                                      bottom: 8),
                              child: ListTile(
                                leading:
                                    CircleAvatar(
                                  backgroundColor:
                                      _getSeverityColor(
                                              severity)
                                          .withOpacity(
                                              0.2),
                                  child: Icon(
                                    Icons
                                        .warning_amber_rounded,
                                    color:
                                        _getSeverityColor(
                                            severity),
                                  ),
                                ),
                                title: Text(
                                  item['type_name'] ??
                                      '-',
                                  style: TextStyle(
                                      fontWeight:
                                          FontWeight
                                              .bold),
                                ),
                                subtitle: Column(
                                  mainAxisSize:
                                      MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                        'ผู้แจ้ง: ${item['reporter_name'] ?? '-'}'),
                                    Text(
                                      'รายละเอียด: ${item['description'] ?? '-'}',
                                      maxLines: 2,
                                      overflow:
                                          TextOverflow
                                              .ellipsis,
                                    ),
                                    Text(
                                      '📍 ${item['station_name'] ?? '-'}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color:
                                            Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Text(
                                  severity,
                                  style: TextStyle(
                                    color:
                                        _getSeverityColor(
                                            severity),
                                    fontWeight:
                                        FontWeight
                                            .bold,
                                  ),
                                ),
                                isThreeLine: true,
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}