import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;
import 'dart:math';
import 'dart:typed_data';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

Database? globalDb;
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  await initGlobalDatabase();
  runApp(const LibraryApp());
}

Future<void> initGlobalDatabase() async {
  String dbPath = await getDatabasesPath();
  String path = p.join(dbPath, 'college_library_final_v18.db'); // 🔴 V18

  globalDb = await openDatabase(
    path, version: 1,
    onCreate: (Database database, int version) async {
      await database.execute('CREATE TABLE books (book_id TEXT PRIMARY KEY, title TEXT, author TEXT, category TEXT, status TEXT, issued_to TEXT, issue_date TEXT, due_date TEXT)');
      await database.execute('CREATE TABLE members (member_id TEXT PRIMARY KEY, name TEXT, course TEXT, phone TEXT, status TEXT)');
      await database.execute('CREATE TABLE history (id INTEGER PRIMARY KEY AUTOINCREMENT, book_id TEXT, title TEXT, member_id TEXT, issue_date TEXT, return_date TEXT, fine INTEGER)');
      await database.execute('CREATE TABLE categories (cat_id TEXT PRIMARY KEY, cat_name TEXT)');
      await database.execute('CREATE TABLE authors (auth_id TEXT PRIMARY KEY, auth_name TEXT)');
      await database.execute('CREATE TABLE publishers (pub_id TEXT PRIMARY KEY, pub_name TEXT)');
      await database.execute('CREATE TABLE reservations (res_id INTEGER PRIMARY KEY AUTOINCREMENT, book_id TEXT, member_id TEXT, res_date TEXT, status TEXT)');
      
      await database.execute("INSERT INTO members(member_id, name, course, phone, status) VALUES('M-101', 'Rahul Kumar', 'BCA', '12345', 'Active')");
      await database.execute("INSERT INTO members(member_id, name, course, phone, status) VALUES('M-102', 'Aditya', 'BCA', '98765', 'Active')");
      
      await database.execute("INSERT INTO categories(cat_id, cat_name) VALUES('C-1', 'Programming'), ('C-2', 'Management'), ('C-3', 'Mathematics'), ('C-4', 'Literature')");
      await database.execute("INSERT INTO authors(auth_id, auth_name) VALUES('A-1', 'R. Nageswara'), ('A-2', 'Eric Matthes')");
      await database.execute("INSERT INTO publishers(pub_id, pub_name) VALUES('P-1', 'O-Reilly'), ('P-2', 'Pearson')");

      await database.execute("INSERT INTO books(book_id, title, author, category, status) VALUES('B-1001', 'Core Java', 'R. Nageswara', 'Programming', 'Available')");
      
      String oldIssue = DateTime.now().subtract(const Duration(days: 20)).toIso8601String();
      String oldDue = DateTime.now().subtract(const Duration(days: 6)).toIso8601String();
      await database.execute("INSERT INTO books(book_id, title, author, category, status, issued_to, issue_date, due_date) VALUES('B-1002', 'Python Crash Course', 'Eric Matthes', 'Programming', 'Borrowed', 'M-101', '$oldIssue', '$oldDue')");

      await database.execute("INSERT INTO reservations(book_id, member_id, res_date, status) VALUES('B-1001', 'M-102', '${DateTime.now().toIso8601String()}', 'Pending')");
    },
  );
}

class LibraryApp extends StatelessWidget {
  const LibraryApp({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(brightness: Brightness.light, primaryColor: const Color(0xFF1E3A8A), scaffoldBackgroundColor: const Color(0xFFF8FAFC), cardColor: Colors.white, fontFamily: 'Segoe UI'),
          darkTheme: ThemeData(brightness: Brightness.dark, primaryColor: const Color(0xFF0F172A), scaffoldBackgroundColor: const Color(0xFF1E293B), cardColor: const Color(0xFF334155), fontFamily: 'Segoe UI'),
          home: const LoginScreen(),
        );
      },
    );
  }
}

// ================= 🔐 LOGIN SCREEN =================
class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController userCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  Future<void> login() async {
    String u = userCtrl.text.trim();
    String p = passCtrl.text.trim();
    
    if (u == 'admin' && p == 'admin') {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MainLayout()));
      return;
    }
    
    if (globalDb != null) {
      var res = await globalDb!.rawQuery("SELECT * FROM members WHERE member_id = '$u' AND phone = '$p'");
      if (res.isNotEmpty) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => StudentDashboard(memberId: u, memberName: res.first['name'].toString())));
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid Credentials! Admin: admin/admin | Student: ID/Phone'), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFF1E3A8A),
      body: Center(
        child: Container(
          width: 400, padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 20)]),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("📚", style: TextStyle(fontSize: 50)), const SizedBox(height: 10),
              const Text("Library Login", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), const SizedBox(height: 30),
              TextField(controller: userCtrl, decoration: const InputDecoration(labelText: "Username / Member ID", border: OutlineInputBorder())), const SizedBox(height: 15),
              TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: "Password / Phone No", border: OutlineInputBorder())), const SizedBox(height: 30),
              ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), minimumSize: const Size(double.infinity, 50)), onPressed: login, child: const Text("LOGIN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))
            ],
          ),
        ),
      ),
    );
  }
}

// ================= 👤 STUDENT DASHBOARD =================
class StudentDashboard extends StatefulWidget {
  final String memberId, memberName;
  const StudentDashboard({Key? key, required this.memberId, required this.memberName}) : super(key: key);
  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  List<Map<String, dynamic>> myHistory = [];
  List<Map<String, dynamic>> myActiveBooks = [];
  int myTotalFine = 0;
  String course = "N/A";
  String phone = "N/A";

  @override
  void initState() { super.initState(); loadMyData(); }

  Future<void> loadMyData() async {
    var hist = await globalDb!.rawQuery("SELECT * FROM history WHERE member_id = '${widget.memberId}' ORDER BY id DESC");
    var active = await globalDb!.rawQuery("SELECT * FROM books WHERE issued_to = '${widget.memberId}'");
    var fineRes = await globalDb!.rawQuery("SELECT SUM(fine) FROM history WHERE member_id = '${widget.memberId}'");
    var memRes = await globalDb!.rawQuery("SELECT * FROM members WHERE member_id = '${widget.memberId}'");

    setState(() { 
      myHistory = hist; 
      myActiveBooks = active;
      myTotalFine = Sqflite.firstIntValue(fineRes) ?? 0; 
      if(memRes.isNotEmpty){
        course = memRes.first['course'].toString();
        phone = memRes.first['phone'].toString();
      }
    });
  }

  int calculateFine(String dueDateStr) {
    if (dueDateStr.isEmpty || dueDateStr == 'null') return 0;
    try { DateTime due = DateTime.parse(dueDateStr); DateTime today = DateTime.now(); if (today.isAfter(due)) return today.difference(due).inDays * 5; } catch (e) { return 0; }
    return 0;
  }

  Widget _buildStudentStatCard(String title, String count, IconData icon, Color color) { 
    return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]), child: Row(children: [Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 30)), const SizedBox(width: 20), Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(title, style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold)), Text(count, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))])])); 
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Student Portal", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)), 
        backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: Colors.white), onPressed: () => themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark),
          IconButton(icon: const Icon(Icons.logout, color: Colors.redAccent), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()))),
          const SizedBox(width: 20),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(gradient: LinearGradient(colors: [isDark ? const Color(0xFF1E293B) : const Color(0xFF3B82F6), isDark ? const Color(0xFF334155) : const Color(0xFF60A5FA)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 15, offset: Offset(0, 5))]),
                child: Row(
                  children: [
                    const CircleAvatar(radius: 40, backgroundColor: Colors.white, child: Icon(Icons.person, size: 50, color: Color(0xFF3B82F6))),
                    const SizedBox(width: 30),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Welcome, ${widget.memberName}!", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 5),
                        Row(children: [
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)), child: Text("ID: ${widget.memberId}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))), const SizedBox(width: 10),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)), child: Text("Course: $course", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))), const SizedBox(width: 10),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)), child: Text("Phone: $phone", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                        ])
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(child: _buildStudentStatCard("Currently Borrowed", myActiveBooks.length.toString(), Icons.book_online, Colors.orange)), const SizedBox(width: 20),
                  Expanded(child: _buildStudentStatCard("Total Books Read", myHistory.length.toString(), Icons.check_circle, Colors.green)), const SizedBox(width: 20),
                  Expanded(child: _buildStudentStatCard("Total Fines Paid", "₹$myTotalFine", Icons.monetization_on, Colors.red)),
                ],
              ),
              const SizedBox(height: 40),
              if (myActiveBooks.isNotEmpty) ...[
                const Text("📖 Currently Borrowed Books (Live Status)", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), 
                const SizedBox(height: 15),
                Container(
                  width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.orange.withOpacity(0.5), width: 2), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]), 
                  child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(
                    headingRowColor: MaterialStateProperty.all(Colors.orange.withOpacity(0.1)),
                    columns: const [DataColumn(label: Text('BOOK ID')), DataColumn(label: Text('TITLE')), DataColumn(label: Text('ISSUE DATE')), DataColumn(label: Text('DUE DATE')), DataColumn(label: Text('LIVE FINE'))],
                    rows: myActiveBooks.map((b) { 
                      int fine = calculateFine(b['due_date']?.toString() ?? '');
                      return DataRow(cells: [
                        DataCell(Text(b['book_id'].toString(), style: const TextStyle(fontWeight: FontWeight.bold))), 
                        DataCell(Text(b['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w600))),
                        DataCell(Text(DateFormat('dd MMM yyyy').format(DateTime.parse(b['issue_date'].toString())))), 
                        DataCell(Text(DateFormat('dd MMM yyyy').format(DateTime.parse(b['due_date'].toString())), style: TextStyle(color: fine > 0 ? Colors.red : Colors.green, fontWeight: FontWeight.bold))),
                        DataCell(Text(fine > 0 ? "₹$fine" : "No Fine", style: TextStyle(color: fine > 0 ? Colors.red : Colors.green, fontWeight: FontWeight.bold, fontSize: 16))),
                      ]); 
                    }).toList(),
                  )))
                ),
                const SizedBox(height: 40),
              ],
              const Text("🕒 My Past Borrowing History", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), 
              const SizedBox(height: 15),
              Container(
                width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]), 
                child: ClipRRect(borderRadius: BorderRadius.circular(15), child: myHistory.isEmpty ? const Padding(padding: EdgeInsets.all(40), child: Center(child: Text("No borrowing history found.", style: TextStyle(fontSize: 16, color: Colors.grey)))) : SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(
                  headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor),
                  columns: const [DataColumn(label: Text('BOOK ID')), DataColumn(label: Text('TITLE')), DataColumn(label: Text('ISSUE DATE')), DataColumn(label: Text('RETURN DATE')), DataColumn(label: Text('FINE PAID'))],
                  rows: myHistory.map((h) => DataRow(cells: [
                    DataCell(Text(h['book_id'].toString(), style: const TextStyle(fontWeight: FontWeight.bold))), 
                    DataCell(Text(h['title'].toString())),
                    DataCell(Text(DateFormat('dd MMM yyyy').format(DateTime.parse(h['issue_date'].toString())))), 
                    DataCell(Text(DateFormat('dd MMM yyyy').format(DateTime.parse(h['return_date'].toString())))),
                    DataCell(Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: h['fine'] > 0 ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text("₹${h['fine']}", style: TextStyle(color: h['fine'] > 0 ? Colors.red : Colors.green, fontWeight: FontWeight.bold)))),
                  ])).toList(),
                )))
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ================= 🛠️ ADMIN MAIN LAYOUT =================
class MainLayout extends StatefulWidget {
  const MainLayout({Key? key}) : super(key: key);
  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  String currentPage = "Dashboard"; 
  String searchBookQuery = ""; String searchMemberQuery = ""; 
  int totalBooks = 0, availableBooks = 0, borrowedBooks = 0, totalMembers = 0, totalRevenue = 0, overdueCount = 0;
  
  bool isSidebarExpanded = true; 
  String databaseLocation = "Loading path..."; // 🔴 Added to hold the DB Path

  List<Map<String, dynamic>> booksList = []; List<Map<String, dynamic>> membersList = []; List<Map<String, dynamic>> transactionsList = []; 
  List<Map<String, dynamic>> overdueList = []; List<Map<String, dynamic>> recentHistoryList = [];
  List<Map<String, dynamic>> categoryList = []; List<Map<String, dynamic>> authorsList = []; List<Map<String, dynamic>> publishersList = []; List<Map<String, dynamic>> reservationsList = [];

  final TextEditingController issueBookIdCtrl = TextEditingController();
  final TextEditingController issueMemberIdCtrl = TextEditingController();

  @override
  void initState() { super.initState(); loadDataFromSQL(); }

  Future<void> loadDataFromSQL() async {
    if (globalDb != null) {
      // 🔴 Fetching Database Physical Path
      String path = await getDatabasesPath();
      String fullDbPath = p.join(path, 'college_library_final_v18.db');

      final tBooks = Sqflite.firstIntValue(await globalDb!.rawQuery('SELECT COUNT(*) FROM books')) ?? 0;
      final aBooks = Sqflite.firstIntValue(await globalDb!.rawQuery("SELECT COUNT(*) FROM books WHERE status='Available'")) ?? 0;
      final bBooks = Sqflite.firstIntValue(await globalDb!.rawQuery("SELECT COUNT(*) FROM books WHERE status='Borrowed'")) ?? 0;
      final tMembers = Sqflite.firstIntValue(await globalDb!.rawQuery('SELECT COUNT(*) FROM members')) ?? 0;
      final rev = Sqflite.firstIntValue(await globalDb!.rawQuery('SELECT SUM(fine) FROM history')) ?? 0;
      
      List<Map<String, dynamic>> bList = searchBookQuery.isEmpty ? await globalDb!.rawQuery('SELECT * FROM books ORDER BY book_id DESC') : await globalDb!.rawQuery("SELECT * FROM books WHERE title LIKE '%$searchBookQuery%' OR author LIKE '%$searchBookQuery%' OR category LIKE '%$searchBookQuery%' ORDER BY book_id DESC");
      List<Map<String, dynamic>> mList = searchMemberQuery.isEmpty ? await globalDb!.rawQuery('SELECT * FROM members ORDER BY member_id DESC') : await globalDb!.rawQuery("SELECT * FROM members WHERE name LIKE '%$searchMemberQuery%' OR course LIKE '%$searchMemberQuery%' OR phone LIKE '%$searchMemberQuery%' ORDER BY member_id DESC");
      List<Map<String, dynamic>> tList = await globalDb!.rawQuery("SELECT b.*, m.name as member_name FROM books b LEFT JOIN members m ON b.issued_to = m.member_id WHERE b.status = 'Borrowed'");
      
      List<Map<String, dynamic>> hList = await globalDb!.rawQuery("SELECT h.*, m.name as member_name FROM history h LEFT JOIN members m ON h.member_id = m.member_id ORDER BY h.id DESC LIMIT 10");
      List<Map<String, dynamic>> cList = await globalDb!.rawQuery("SELECT * FROM categories ORDER BY cat_id ASC");
      List<Map<String, dynamic>> aList = await globalDb!.rawQuery("SELECT * FROM authors ORDER BY auth_id ASC");
      List<Map<String, dynamic>> pList = await globalDb!.rawQuery("SELECT * FROM publishers ORDER BY pub_id ASC");
      List<Map<String, dynamic>> rList = await globalDb!.rawQuery("SELECT r.*, b.title, m.name as member_name FROM reservations r LEFT JOIN books b ON r.book_id = b.book_id LEFT JOIN members m ON r.member_id = m.member_id ORDER BY res_id DESC");

      List<Map<String, dynamic>> oList = [];
      DateTime today = DateTime.now();
      for (var txn in tList) {
        if (txn['due_date'] != null && today.isAfter(DateTime.parse(txn['due_date'].toString()))) oList.add(txn);
      }

      setState(() { 
        databaseLocation = fullDbPath; // 🔴 Set path
        totalBooks = tBooks; availableBooks = aBooks; borrowedBooks = bBooks; totalMembers = tMembers; totalRevenue = rev; 
        booksList = bList; membersList = mList; transactionsList = tList; overdueList = oList; overdueCount = oList.length; 
        recentHistoryList = hList; categoryList = cList; authorsList = aList; publishersList = pList; reservationsList = rList;
      });
    }
  }

  Future<void> printPDFReport() async {
    final pdf = pw.Document();
    pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text("Library Enterprise - Master Report", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)), pw.SizedBox(height: 10),
              pw.Text("Generated on: ${DateFormat('dd MMM yyyy - hh:mm a').format(DateTime.now())}"), pw.SizedBox(height: 20),
              pw.Text("System Summary:", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.Text("Total Books: $totalBooks | Total Members: $totalMembers | Total Revenue: Rs. $totalRevenue"), pw.SizedBox(height: 20),
              pw.Text("Active Borrowed Books:", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)), pw.SizedBox(height: 10),
              pw.TableHelper.fromTextArray(context: context, headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300), headers: ['Book ID', 'Title', 'Member ID', 'Issue Date', 'Due Date'], data: transactionsList.map((txn) => [txn['book_id'], txn['title'], txn['issued_to'], DateFormat('dd MMM').format(DateTime.parse(txn['issue_date'].toString())), DateFormat('dd MMM').format(DateTime.parse(txn['due_date'].toString()))]).toList()),
          ]);
        }));
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  Future<void> exportToCSV() async {
    List<List<dynamic>> rows = [["Book ID", "Title", "Author", "Category", "Status"]];
    for (var book in booksList) { rows.add([book['book_id'], book['title'], book['author'], book['category'] ?? 'General', book['status']]); }
    String csvData = rows.map((row) => row.join(',')).join('\n');
    await Printing.sharePdf(bytes: Uint8List.fromList(csvData.codeUnits), filename: 'Library_Books_Export.csv');
  }

  void showNotificationDialog() {
    showDialog(context: context, builder: (context) => AlertDialog(
        title: const Text("Overdue Alerts 🔔", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: SizedBox(width: 400, height: 300, child: overdueList.isEmpty ? const Center(child: Text("No overdue books today! 🎉")) : ListView.builder(itemCount: overdueList.length, itemBuilder: (context, i) => ListTile(leading: const Icon(Icons.warning, color: Colors.red), title: Text("${overdueList[i]['title']} (ID: ${overdueList[i]['book_id']})"), subtitle: Text("Borrowed by: ${overdueList[i]['member_name']} | Due: ${DateFormat('dd MMM').format(DateTime.parse(overdueList[i]['due_date'].toString()))}"), trailing: Text("₹${calculateFine(overdueList[i]['due_date'].toString())}", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))))),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close"))],
    ));
  }

  int calculateFine(String dueDateStr) {
    if (dueDateStr.isEmpty || dueDateStr == 'null') return 0;
    try { DateTime due = DateTime.parse(dueDateStr); DateTime today = DateTime.now(); if (today.isAfter(due)) return today.difference(due).inDays * 5; } catch (e) { return 0; }
    return 0;
  }

  Future<void> issueBookLogic(String bId, String mId) async {
    if (bId.isEmpty || mId.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Fields cannot be empty!'), backgroundColor: Colors.red)); return; }
    var bookCheck = await globalDb!.rawQuery("SELECT * FROM books WHERE book_id = '$bId'");
    var memberCheck = await globalDb!.rawQuery("SELECT * FROM members WHERE member_id = '$mId'");
    if (bookCheck.isNotEmpty && bookCheck.first['status'].toString() == 'Available' && memberCheck.isNotEmpty) {
      String iDate = DateTime.now().toIso8601String(); String dDate = DateTime.now().add(const Duration(days: 14)).toIso8601String(); 
      await globalDb!.rawUpdate("UPDATE books SET status = 'Borrowed', issued_to = ?, issue_date = ?, due_date = ? WHERE book_id = ?", [mId, iDate, dDate, bId]);
      issueBookIdCtrl.clear(); issueMemberIdCtrl.clear(); loadDataFromSQL(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book Issued Successfully!'), backgroundColor: Colors.green));
    } else { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Invalid ID or Book already issued!'), backgroundColor: Colors.red)); }
  }

  Future<void> returnBookLogic(String bookId) async {
    var book = await globalDb!.rawQuery("SELECT * FROM books WHERE book_id = ?", [bookId]);
    if (book.isNotEmpty) {
      String mId = book.first['issued_to'].toString(); String title = book.first['title'].toString();
      String iDate = book.first['issue_date'].toString(); String dDate = book.first['due_date'].toString();
      String rDate = DateTime.now().toIso8601String(); int fine = calculateFine(dDate);
      await globalDb!.rawInsert("INSERT INTO history (book_id, title, member_id, issue_date, return_date, fine) VALUES (?, ?, ?, ?, ?, ?)", [bookId, title, mId, iDate, rDate, fine]);
      await globalDb!.rawUpdate("UPDATE books SET status = 'Available', issued_to = NULL, issue_date = NULL, due_date = NULL WHERE book_id = ?", [bookId]);
      loadDataFromSQL(); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(fine > 0 ? 'Returned! Fine Collected: ₹$fine' : 'Returned Successfully!'), backgroundColor: Colors.blue));
    }
  }

  void showQuickIssueDialog(String bookId) {
    TextEditingController mCtrl = TextEditingController();
    showDialog(context: context, builder: (context) => AlertDialog(title: Text("Issue Book: $bookId"), content: TextField(controller: mCtrl, decoration: const InputDecoration(labelText: "Member ID (e.g. M-101)")), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B)), onPressed: () { if(mCtrl.text.trim().isEmpty){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ID is required!'), backgroundColor: Colors.red)); return; } issueBookLogic(bookId, mCtrl.text.trim()); Navigator.pop(context); }, child: const Text("Issue", style: TextStyle(color: Colors.white)))]));
  }

  Future<void> showStudentProfile(String memberId, String memberName) async {
    var history = await globalDb!.rawQuery("SELECT * FROM history WHERE member_id = ? ORDER BY id DESC", [memberId]);
    showDialog(context: context, builder: (context) => AlertDialog(title: Text("Profile: $memberName ($memberId)"), content: SizedBox(width: 600, height: 400, child: history.isEmpty ? const Center(child: Text("No history.")) : ListView.builder(itemCount: history.length, itemBuilder: (context, index) {
      var item = history[index]; int fineAmt = int.tryParse(item['fine']?.toString() ?? '0') ?? 0;
      return Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(leading: const Icon(Icons.history, color: Colors.blue), title: Text(item['title']?.toString() ?? ''), subtitle: Text("Returned: ${DateFormat('dd MMM yyyy').format(DateTime.parse(item['return_date'].toString()))}"), trailing: Text("Fine: ₹$fineAmt", style: TextStyle(color: fineAmt > 0 ? Colors.red : Colors.green, fontWeight: FontWeight.bold, fontSize: 16))));
    })), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close"))]));
  }

  Future<void> addBookToSQL(String title, String author, String category) async { 
    if(title.isEmpty || author.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title and Author are required!'), backgroundColor: Colors.red)); return; }
    String newId = "B-${Random().nextInt(9000) + 1000}"; 
    await globalDb!.rawInsert('INSERT INTO books(book_id, title, author, category, status) VALUES(?, ?, ?, ?, ?)', [newId, title, author, category, 'Available']); loadDataFromSQL(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book Added!'), backgroundColor: Colors.green));
  }
  
  Future<void> deleteBook(String id) async { 
    var check = await globalDb!.rawQuery("SELECT status FROM books WHERE book_id = '$id'");
    if(check.isNotEmpty && check.first['status'] == 'Borrowed') { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot delete: Book is currently borrowed!'), backgroundColor: Colors.red)); return; }
    await globalDb!.rawDelete('DELETE FROM books WHERE book_id = ?', [id]); loadDataFromSQL(); 
  }

  Future<void> addMemberToSQL(String name, String course, String phone) async { 
    if(name.isEmpty || phone.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name and Phone are required!'), backgroundColor: Colors.red)); return; }
    String newId = "M-${Random().nextInt(9000) + 1000}"; 
    await globalDb!.rawInsert('INSERT INTO members(member_id, name, course, phone, status) VALUES(?, ?, ?, ?, ?)', [newId, name, course, phone, 'Active']); loadDataFromSQL(); 
  }

  Future<void> deleteMember(String id) async { 
    var check = await globalDb!.rawQuery("SELECT * FROM books WHERE issued_to = '$id'");
    if(check.isNotEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot delete: Member has unreturned books!'), backgroundColor: Colors.red)); return; }
    await globalDb!.rawDelete('DELETE FROM members WHERE member_id = ?', [id]); loadDataFromSQL(); 
  }
  
  Future<void> addAuthorToSQL(String name) async { if(name.isEmpty) return; String newId = "A-${Random().nextInt(900) + 100}"; await globalDb!.rawInsert('INSERT INTO authors(auth_id, auth_name) VALUES(?, ?)', [newId, name]); loadDataFromSQL(); }
  Future<void> addPublisherToSQL(String name) async { if(name.isEmpty) return; String newId = "P-${Random().nextInt(900) + 100}"; await globalDb!.rawInsert('INSERT INTO publishers(pub_id, pub_name) VALUES(?, ?)', [newId, name]); loadDataFromSQL(); }
  Future<void> addReservationToSQL(String bId, String mId) async { if(bId.isEmpty || mId.isEmpty) return; await globalDb!.rawInsert('INSERT INTO reservations(book_id, member_id, res_date, status) VALUES(?, ?, ?, ?)', [bId, mId, DateTime.now().toIso8601String(), 'Pending']); loadDataFromSQL(); }

  Widget _buildMenuItem(String title, IconData icon) {
    bool isActive = currentPage == title;
    return InkWell(
      onTap: () => setState(() { currentPage = title; searchBookQuery = ""; searchMemberQuery = ""; loadDataFromSQL(); }),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: isActive ? Colors.blueAccent.withOpacity(0.2) : Colors.transparent, borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Row(
            mainAxisAlignment: isSidebarExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Icon(icon, color: isActive ? Colors.blueAccent : Colors.white70),
              if (isSidebarExpanded) ...[
                const SizedBox(width: 15),
                Text(title, style: TextStyle(color: isActive ? Colors.blueAccent : Colors.white70, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
              ]
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: isSidebarExpanded ? 260 : 80, 
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFF1E3A8A),
            child: Column(
              crossAxisAlignment: isSidebarExpanded ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                IconButton(
                  icon: Icon(isSidebarExpanded ? Icons.menu_open : Icons.menu, color: Colors.white),
                  onPressed: () => setState(() => isSidebarExpanded = !isSidebarExpanded),
                ),
                if (isSidebarExpanded) const Padding(padding: EdgeInsets.only(left: 20, bottom: 20), child: Text("📚 ADMIN", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
                const SizedBox(height: 10),
                
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: isSidebarExpanded ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                      children: [
                        _buildMenuItem("Dashboard", Icons.dashboard), 
                        _buildMenuItem("Books", Icons.book), 
                        _buildMenuItem("Members", Icons.people), 
                        _buildMenuItem("Transactions", Icons.swap_horiz),
                        
                        if (isSidebarExpanded) const Padding(padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10), child: Text("DATABASE", style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold))),
                        _buildMenuItem("Authors", Icons.person_pin),
                        _buildMenuItem("Publishers", Icons.domain),
                        _buildMenuItem("Reservations", Icons.event_seat),
                      ],
                    ),
                  ),
                ),
                
                if (isSidebarExpanded)
                  Container(
                    margin: const EdgeInsets.all(20), padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(15)),
                    child: Row(children: [
                      const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.person, color: Colors.white)), const SizedBox(width: 10),
                      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Admin", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), Text("System Manager", style: TextStyle(color: Colors.white70, fontSize: 12))])),
                      IconButton(icon: const Icon(Icons.logout, color: Colors.redAccent), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen())))
                    ]),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: IconButton(icon: const Icon(Icons.logout, color: Colors.redAccent), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()))),
                  )
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20), color: Theme.of(context).cardColor,
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(currentPage, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)), 
                    Row(children: [
                      IconButton(icon: const Icon(Icons.download, color: Colors.green), tooltip: "Export CSV", onPressed: exportToCSV), const SizedBox(width: 10),
                      IconButton(icon: const Icon(Icons.picture_as_pdf, color: Colors.redAccent), tooltip: "Generate PDF", onPressed: printPDFReport), const SizedBox(width: 10),
                      Stack(children: [IconButton(icon: const Icon(Icons.notifications, color: Colors.orange), onPressed: showNotificationDialog), if (overdueCount > 0) Positioned(right: 8, top: 8, child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), constraints: const BoxConstraints(minWidth: 16, minHeight: 16), child: Text('$overdueCount', style: const TextStyle(color: Colors.white, fontSize: 10), textAlign: TextAlign.center)))]), const SizedBox(width: 10),
                      IconButton(icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode), onPressed: () { themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark; }),
                    ])
                  ]),
                ),
                Expanded(child: Padding(padding: const EdgeInsets.all(30.0), child: _buildCurrentPage())),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPage() {
    switch (currentPage) {
      case "Dashboard": return _buildDashboardPage();
      case "Books": return _buildBooksPage();
      case "Members": return _buildMembersPage();
      case "Transactions": return _buildTransactionsPage();
      case "Authors": return _buildAuthorsPage();
      case "Publishers": return _buildPublishersPage();
      case "Reservations": return _buildReservationsPage();
      default: return const SizedBox();
    }
  }

  Widget _buildDashboardPage() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // 🔴 Database Path Banner for Viva Presentation
        Container(
          margin: const EdgeInsets.only(bottom: 20), padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.blueAccent)),
          child: Row(
            children: [
              const Icon(Icons.folder_special, color: Colors.blueAccent), const SizedBox(width: 10),
              Expanded(child: Text("Live Database Location: $databaseLocation", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent))),
            ]
          )
        ),
        Row(
          children: [
            Expanded(flex: 1, child: Container(height: 220, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, 5))]), child: Row(children: [
              Expanded(child: totalBooks == 0 ? const Center(child: Text("No Data")) : PieChart(PieChartData(sectionsSpace: 5, centerSpaceRadius: 40, sections: [PieChartSectionData(color: Colors.green, value: availableBooks.toDouble(), title: '$availableBooks', radius: 50, titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)), PieChartSectionData(color: Colors.orange, value: borrowedBooks.toDouble(), title: '$borrowedBooks', radius: 50, titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white))]))),
              Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Container(width: 15, height: 15, decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 10), const Text("Available Books", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))]), const SizedBox(height: 15), Row(children: [Container(width: 15, height: 15, decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 10), const Text("Borrowed Books", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))])])
            ]))),
            const SizedBox(width: 20),
            Expanded(flex: 1, child: Column(children: [
              _buildStatCard("Total Books", totalBooks.toString(), Icons.my_library_books, Colors.blue), const SizedBox(height: 10),
              _buildStatCard("Registered Members", totalMembers.toString(), Icons.people_alt, Colors.purple), const SizedBox(height: 10),
              _buildStatCard("Revenue Collected", "₹$totalRevenue", Icons.account_balance_wallet, Colors.teal),
            ]))
          ],
        ),
        const SizedBox(height: 30),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Recent System Activities", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)), const SizedBox(height: 10),
                    Expanded(child: Container(decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]), child: recentHistoryList.isEmpty ? const Center(child: Text("No activity.")) : ListView.separated(itemCount: recentHistoryList.length, separatorBuilder: (context, index) => const Divider(height: 1), itemBuilder: (context, index) { var h = recentHistoryList[index]; return ListTile(leading: const CircleAvatar(backgroundColor: Color(0xFFEFF6FF), child: Icon(Icons.history, color: Colors.blueAccent)), title: Text("Book '${h['title']}' returned by ${h['member_name'] ?? h['member_id']}", style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text("Returned on: ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(h['return_date'].toString()))}"), trailing: Text(h['fine'] > 0 ? "Fine: ₹${h['fine']}" : "No Fine", style: TextStyle(color: h['fine'] > 0 ? Colors.red : Colors.green, fontWeight: FontWeight.bold))); })))
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Book Categories", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)), const SizedBox(height: 10),
                    Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(child: DataTable(headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor), columns: const [DataColumn(label: Text('CAT ID')), DataColumn(label: Text('NAME'))], rows: categoryList.map((cat) => DataRow(cells: [DataCell(Text(cat['cat_id'].toString(), style: const TextStyle(fontWeight: FontWeight.bold))), DataCell(Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.purple.withOpacity(0.1), borderRadius: BorderRadius.circular(5)), child: Text(cat['cat_name'].toString(), style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold))))])).toList())))))
                  ],
                ),
              ),
            ],
          ),
        )
      ]);
  }

  Widget _buildStatCard(String title, String count, IconData icon, Color color) { return Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]), child: Row(children: [Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 28)), const SizedBox(width: 20), Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold)), Text(count, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))])])); }

  Widget _buildBooksPage() {
    return Column(children: [
        Row(children: [Expanded(child: TextField(onChanged: (val) { setState(() => searchBookQuery = val); loadDataFromSQL(); }, decoration: InputDecoration(hintText: "Search Title or Category...", prefixIcon: const Icon(Icons.search), fillColor: Theme.of(context).cardColor, filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)))), const SizedBox(width: 20), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20)), icon: const Icon(Icons.add, color: Colors.white), label: const Text("Add Book", style: TextStyle(color: Colors.white, fontSize: 16)), onPressed: () { TextEditingController tCtrl = TextEditingController(), aCtrl = TextEditingController(), cCtrl = TextEditingController(); showDialog(context: context, builder: (context) => AlertDialog(title: const Text("New Book"), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: tCtrl, decoration: const InputDecoration(labelText: "Title (Required)")), TextField(controller: aCtrl, decoration: const InputDecoration(labelText: "Author (Required)")), TextField(controller: cCtrl, decoration: const InputDecoration(labelText: "Category"))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)), onPressed: () { addBookToSQL(tCtrl.text, aCtrl.text, cCtrl.text); Navigator.pop(context); }, child: const Text("Save", style: TextStyle(color: Colors.white)))])); })]),
        const SizedBox(height: 20),
        Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15)]), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(
          headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor), dataRowHeight: 60,
          columns: const [DataColumn(label: Text('BOOK ID')), DataColumn(label: Text('TITLE')), DataColumn(label: Text('CATEGORY')), DataColumn(label: Text('STATUS')), DataColumn(label: Text('ACTIONS'))],
          rows: booksList.map((book) { String bId = book['book_id']?.toString() ?? ''; String bStatus = book['status']?.toString() ?? ''; return DataRow(cells: [DataCell(Text(bId, style: const TextStyle(fontWeight: FontWeight.bold))), DataCell(Row(children: [const Icon(Icons.menu_book, color: Colors.grey), const SizedBox(width: 10), Text(book['title']?.toString() ?? '')])), DataCell(Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.purple.withOpacity(0.1), borderRadius: BorderRadius.circular(5)), child: Text(book['category']?.toString() ?? 'General', style: const TextStyle(color: Colors.purple)))), DataCell(Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: bStatus == 'Available' ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(20)), child: Text(bStatus, style: TextStyle(color: bStatus == 'Available' ? Colors.green : Colors.orange)))), DataCell(Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: Icon(bStatus == 'Available' ? Icons.handshake : Icons.keyboard_return, color: bStatus == 'Available' ? Colors.blue : Colors.orange), onPressed: () { if (bStatus == 'Available') showQuickIssueDialog(bId); else returnBookLogic(bId); }), IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteBook(bId))]))]); }).toList(),
        ))))))
      ]);
  }

  Widget _buildMembersPage() {
    return Column(children: [
        Row(children: [Expanded(child: TextField(onChanged: (val) { setState(() => searchMemberQuery = val); loadDataFromSQL(); }, decoration: InputDecoration(hintText: "Search Members...", prefixIcon: const Icon(Icons.search), fillColor: Theme.of(context).cardColor, filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)))), const SizedBox(width: 20), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20)), icon: const Icon(Icons.person_add, color: Colors.white), label: const Text("Register Member", style: TextStyle(color: Colors.white, fontSize: 16)), onPressed: () { TextEditingController nCtrl = TextEditingController(), cCtrl = TextEditingController(), pCtrl = TextEditingController(); showDialog(context: context, builder: (context) => AlertDialog(title: const Text("New Member"), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: nCtrl, decoration: const InputDecoration(labelText: "Name (Required)")), TextField(controller: cCtrl, decoration: const InputDecoration(labelText: "Course")), TextField(controller: pCtrl, decoration: const InputDecoration(labelText: "Phone (Required)"))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)), onPressed: () { addMemberToSQL(nCtrl.text, cCtrl.text, pCtrl.text); Navigator.pop(context); }, child: const Text("Save", style: TextStyle(color: Colors.white)))])); })]),
        const SizedBox(height: 20),
        Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15)]), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(
          headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor), dataRowHeight: 60,
          columns: const [DataColumn(label: Text('ID')), DataColumn(label: Text('NAME')), DataColumn(label: Text('COURSE')), DataColumn(label: Text('HISTORY')), DataColumn(label: Text('ACTIONS'))],
          rows: membersList.map((mem) { String mId = mem['member_id']?.toString() ?? ''; String mName = mem['name']?.toString() ?? ''; return DataRow(cells: [DataCell(Text(mId, style: const TextStyle(fontWeight: FontWeight.bold))), DataCell(Row(children: [const CircleAvatar(radius: 14, backgroundColor: Color(0xFFE2E8F0), child: Icon(Icons.person, size: 18, color: Colors.grey)), const SizedBox(width: 12), Text(mName)])), DataCell(Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(5)), child: Text(mem['course']?.toString() ?? 'N/A', style: const TextStyle(color: Colors.blue)))), DataCell(ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6)), icon: const Icon(Icons.history, color: Colors.white, size: 16), label: const Text("View Profile", style: TextStyle(color: Colors.white)), onPressed: () => showStudentProfile(mId, mName))), DataCell(IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteMember(mId)))]); }).toList(),
        ))))))
      ]);
  }

  Widget _buildTransactionsPage() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(25), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15)]), child: Row(children: [Expanded(child: TextField(controller: issueBookIdCtrl, decoration: InputDecoration(labelText: "Book ID (e.g. B-1001)", border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), prefixIcon: const Icon(Icons.book)))), const SizedBox(width: 20), Expanded(child: TextField(controller: issueMemberIdCtrl, decoration: InputDecoration(labelText: "Member ID (e.g. M-101)", border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), prefixIcon: const Icon(Icons.person)))), const SizedBox(width: 20), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 22)), icon: const Icon(Icons.handshake, color: Colors.white), label: const Text("Issue Book", style: TextStyle(color: Colors.white)), onPressed: () => issueBookLogic(issueBookIdCtrl.text.trim(), issueMemberIdCtrl.text.trim()))])),
        const SizedBox(height: 30), const Text("Active Issues & Late Fees", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 15),
        Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15)]), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(
          headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor), dataRowHeight: 60,
          columns: const [DataColumn(label: Text('BOOK INFO')), DataColumn(label: Text('MEMBER INFO')), DataColumn(label: Text('ISSUE DATE')), DataColumn(label: Text('DUE DATE')), DataColumn(label: Text('FINE')), DataColumn(label: Text('ACTION'))],
          rows: transactionsList.map((txn) { String bId = txn['book_id']?.toString() ?? ''; int fine = calculateFine(txn['due_date']?.toString() ?? ''); return DataRow(cells: [DataCell(Text("$bId - ${txn['title']}", style: const TextStyle(fontWeight: FontWeight.w600))), DataCell(Text("${txn['issued_to']} - ${txn['member_name']}")), DataCell(Text(DateFormat('dd MMM yyyy').format(DateTime.parse(txn['issue_date'].toString())), style: const TextStyle(color: Colors.grey))), DataCell(Text(DateFormat('dd MMM yyyy').format(DateTime.parse(txn['due_date'].toString())), style: TextStyle(color: fine > 0 ? Colors.red : Colors.green, fontWeight: FontWeight.bold))), DataCell(Text("₹$fine", style: TextStyle(color: fine > 0 ? Colors.red : Colors.grey, fontWeight: FontWeight.bold, fontSize: 16))), DataCell(ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)), icon: const Icon(Icons.keyboard_return, color: Colors.white, size: 16), label: const Text("Return", style: TextStyle(color: Colors.white)), onPressed: () => returnBookLogic(bId)))]); }).toList(),
        ))))))
      ]);
  }

  Widget _buildAuthorsPage() {
    return Column(children: [
        Row(children: [const Text("Manage Authors", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const Spacer(), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), padding: const EdgeInsets.all(20)), icon: const Icon(Icons.add, color: Colors.white), label: const Text("Add Author", style: TextStyle(color: Colors.white)), onPressed: () { TextEditingController aCtrl = TextEditingController(); showDialog(context: context, builder: (context) => AlertDialog(title: const Text("New Author"), content: TextField(controller: aCtrl, decoration: const InputDecoration(labelText: "Author Name")), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)), onPressed: () { addAuthorToSQL(aCtrl.text); Navigator.pop(context); }, child: const Text("Save", style: TextStyle(color: Colors.white)))])); })]),
        const SizedBox(height: 20),
        Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15)]), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(child: DataTable(
          headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor),
          columns: const [DataColumn(label: Text('AUTHOR ID')), DataColumn(label: Text('AUTHOR NAME')), DataColumn(label: Text('ACTIONS'))],
          rows: authorsList.map((a) => DataRow(cells: [DataCell(Text(a['auth_id'].toString(), style: const TextStyle(fontWeight: FontWeight.bold))), DataCell(Text(a['auth_name'].toString())), DataCell(IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () { globalDb!.rawDelete("DELETE FROM authors WHERE auth_id = ?", [a['auth_id']]); loadDataFromSQL(); }))])).toList(),
        )))))
      ]);
  }

  Widget _buildPublishersPage() {
    return Column(children: [
        Row(children: [const Text("Manage Publishers", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const Spacer(), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), padding: const EdgeInsets.all(20)), icon: const Icon(Icons.add, color: Colors.white), label: const Text("Add Publisher", style: TextStyle(color: Colors.white)), onPressed: () { TextEditingController pCtrl = TextEditingController(); showDialog(context: context, builder: (context) => AlertDialog(title: const Text("New Publisher"), content: TextField(controller: pCtrl, decoration: const InputDecoration(labelText: "Publisher Name")), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)), onPressed: () { addPublisherToSQL(pCtrl.text); Navigator.pop(context); }, child: const Text("Save", style: TextStyle(color: Colors.white)))])); })]),
        const SizedBox(height: 20),
        Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15)]), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(child: DataTable(
          headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor),
          columns: const [DataColumn(label: Text('PUB ID')), DataColumn(label: Text('PUBLISHER NAME')), DataColumn(label: Text('ACTIONS'))],
          rows: publishersList.map((p) => DataRow(cells: [DataCell(Text(p['pub_id'].toString(), style: const TextStyle(fontWeight: FontWeight.bold))), DataCell(Text(p['pub_name'].toString())), DataCell(IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () { globalDb!.rawDelete("DELETE FROM publishers WHERE pub_id = ?", [p['pub_id']]); loadDataFromSQL(); }))])).toList(),
        )))))
      ]);
  }

  Widget _buildReservationsPage() {
    return Column(children: [
        Row(children: [const Text("Book Reservations", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const Spacer(), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6), padding: const EdgeInsets.all(20)), icon: const Icon(Icons.add, color: Colors.white), label: const Text("New Reservation", style: TextStyle(color: Colors.white)), onPressed: () { TextEditingController bCtrl = TextEditingController(), mCtrl = TextEditingController(); showDialog(context: context, builder: (context) => AlertDialog(title: const Text("Advance Booking"), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: bCtrl, decoration: const InputDecoration(labelText: "Book ID")), TextField(controller: mCtrl, decoration: const InputDecoration(labelText: "Member ID"))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6)), onPressed: () { addReservationToSQL(bCtrl.text, mCtrl.text); Navigator.pop(context); }, child: const Text("Reserve", style: TextStyle(color: Colors.white)))])); })]),
        const SizedBox(height: 20),
        Expanded(child: Container(width: double.infinity, decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15)]), child: ClipRRect(borderRadius: BorderRadius.circular(15), child: SingleChildScrollView(child: DataTable(
          headingRowColor: MaterialStateProperty.all(Theme.of(context).scaffoldBackgroundColor),
          columns: const [DataColumn(label: Text('RES ID')), DataColumn(label: Text('BOOK TITLE')), DataColumn(label: Text('MEMBER')), DataColumn(label: Text('DATE')), DataColumn(label: Text('STATUS'))],
          rows: reservationsList.map((r) => DataRow(cells: [
            DataCell(Text(r['res_id'].toString(), style: const TextStyle(fontWeight: FontWeight.bold))), 
            DataCell(Text("${r['book_id']} - ${r['title'] ?? 'Unknown'}")), 
            DataCell(Text("${r['member_id']} - ${r['member_name'] ?? 'Unknown'}")), 
            DataCell(Text(DateFormat('dd MMM yyyy').format(DateTime.parse(r['res_date'].toString())))), 
            DataCell(Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Text(r['status'].toString(), style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold))))
          ])).toList(),
        )))))
      ]);
  }
}