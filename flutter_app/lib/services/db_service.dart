// ============================================================
//  services/db_service.dart — SQLite untuk history ringkasan
// ============================================================

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/summary.dart';

class DbService {
  static Database? _db;

  static Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'summaries.db');

    return openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE summaries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            url TEXT NOT NULL,
            summary TEXT NOT NULL,
            source TEXT NOT NULL,
            language TEXT NOT NULL DEFAULT 'auto',
            word_count INTEGER NOT NULL,
            transcript_word_count INTEGER NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Migrasi dari v1 ke v2: tambah kolom language
        if (oldVersion < 2) {
          await db.execute("ALTER TABLE summaries ADD COLUMN language TEXT NOT NULL DEFAULT 'auto'");
        }
      },
    );
  }

  static Future<Summary> save(Summary summary) async {
    final database = await db;
    final map = summary.toMap()..remove('id');
    final id = await database.insert('summaries', map);
    return Summary(
      id: id,
      url: summary.url,
      summary: summary.summary,
      source: summary.source,
      language: summary.language,
      wordCount: summary.wordCount,
      transcriptWordCount: summary.transcriptWordCount,
      createdAt: summary.createdAt,
    );
  }

  static Future<List<Summary>> getAll() async {
    final database = await db;
    final maps = await database.query('summaries', orderBy: 'created_at DESC');
    return maps.map((m) => Summary.fromMap(m)).toList();
  }

  static Future<void> delete(int id) async {
    final database = await db;
    await database.delete('summaries', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> deleteAll() async {
    final database = await db;
    await database.delete('summaries');
  }
}
