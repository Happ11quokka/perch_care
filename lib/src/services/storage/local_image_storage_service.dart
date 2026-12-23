import 'dart:io' show Platform;
import 'dart:typed_data';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../api/token_service.dart';

/// 이미지 소유자 타입 상수
class ImageOwnerType {
  static const userProfile = 'user_profile';
  static const petProfile = 'pet_profile';
  static const healthCheck = 'health_check';
}

/// SQLite 기반 로컬 이미지 저장 서비스 (인메모리 LRU 캐시 포함)
class LocalImageStorageService {
  static const _dbName = 'perch_care_images.db';
  static const _dbVersion = 2;
  static const _tableName = 'local_images';
  static const _maxCacheSize = 20;

  static LocalImageStorageService? _instance;
  static LocalImageStorageService get instance =>
      _instance ??= LocalImageStorageService._();

  LocalImageStorageService._();

  Database? _db;

  // 인메모리 LRU 캐시
  final Map<String, Uint8List> _memoryCache = {};

  String _cacheKey(String ownerType, String ownerId) => '${ownerType}_$ownerId';

  /// 앱 시작 시 호출 (main.dart)
  Future<void> init() async {
    if (_db != null) return;

    // macOS/Linux/Windows 데스크톱에서는 FFI 사용
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, _dbName);
    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: (db, from, to) async {
        if (from < 2) {
          await db.execute('ALTER TABLE $_tableName ADD COLUMN user_id TEXT');
        }
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_type TEXT NOT NULL,
        owner_id TEXT NOT NULL,
        image_bytes BLOB NOT NULL,
        created_at TEXT NOT NULL,
        user_id TEXT
      )
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX idx_owner
      ON $_tableName(owner_type, owner_id)
    ''');
  }

  /// 이미지 저장 (기존 이미지가 있으면 덮어쓰기)
  Future<void> saveImage({
    required String ownerType,
    required String ownerId,
    required Uint8List imageBytes,
  }) async {
    await _db!.insert(
      _tableName,
      {
        'owner_type': ownerType,
        'owner_id': ownerId,
        'image_bytes': imageBytes,
        'created_at': DateTime.now().toIso8601String(),
        'user_id': TokenService.instance.ownerId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    // 메모리 캐시 동기화
    final key = _cacheKey(ownerType, ownerId);
    _memoryCache[key] = imageBytes;
    _evictIfNeeded();
  }

  /// 이미지 조회 (메모리 캐시 → SQLite fallback)
  Future<Uint8List?> getImage({
    required String ownerType,
    required String ownerId,
  }) async {
    final key = _cacheKey(ownerType, ownerId);

    // 1순위: 메모리 캐시
    if (_memoryCache.containsKey(key)) {
      return _memoryCache[key];
    }

    // 2순위: SQLite
    final rows = await _db!.query(
      _tableName,
      columns: ['image_bytes'],
      where: 'owner_type = ? AND owner_id = ?',
      whereArgs: [ownerType, ownerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final bytes = rows.first['image_bytes'] as Uint8List?;
    if (bytes != null) {
      _memoryCache[key] = bytes;
      _evictIfNeeded();
    }
    return bytes;
  }

  /// 특정 이미지 삭제
  Future<void> deleteImage({
    required String ownerType,
    required String ownerId,
  }) async {
    await _db!.delete(
      _tableName,
      where: 'owner_type = ? AND owner_id = ?',
      whereArgs: [ownerType, ownerId],
    );
    _memoryCache.remove(_cacheKey(ownerType, ownerId));
  }

  // 주인이 적히지 않은 이미지는 이 칸이 생기기 전의 것이다. 그때는 로그아웃하면 모두 지웠으므로
  // 지금 로그인한 사용자의 것이다. 다만 로그인이 풀린 채 업데이트했으면 누구의 것인지 모르고
  // ([_unknownOwner]), 이 사용자나 이 사용자의 새에 딸린 사진일 때만 이 사용자의 것으로 본다.
  // `also`는 그 새와 건강 확인의 ID다.

  static const _unknownOwner = '';

  /// 앞 사람을 모르는 채 새로 로그인한다. 새 ID로 찾는 사진은 그 새의 주인에게만 보인다.
  Future<void> markOwnerUnknown() =>
      _db!.update(_tableName, {'user_id': _unknownOwner}, where: 'user_id IS NULL');

  /// 로그아웃. 이 휴대폰에만 있는 사진이라 지우지 않고 주인을 적어 둔다.
  Future<void> keepForUser(
    String userId, {
    Set<String> also = const {},
  }) async {
    final ids = [userId, ...also];
    await _db!.update(
      _tableName,
      {'user_id': userId},
      where: 'user_id IS NULL OR (user_id = ? AND owner_id IN '
          '(${List.filled(ids.length, '?').join(', ')}))',
      whereArgs: [_unknownOwner, ...ids],
    );
    _memoryCache.clear();
  }

  /// 탈퇴. 이 사용자의 이미지를 모두 지운다.
  Future<void> deleteForUser(
    String userId, {
    Set<String> also = const {},
  }) async {
    await keepForUser(userId, also: also);
    await _db!.delete(_tableName, where: 'user_id = ?', whereArgs: [userId]);
  }

  /// LRU 캐시 크기 초과 시 가장 오래된 항목 제거
  void _evictIfNeeded() {
    while (_memoryCache.length > _maxCacheSize) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
  }
}
