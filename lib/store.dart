import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'mail.dart';
class Vault {
  static const _storage=FlutterSecureStorage(aOptions:AndroidOptions(encryptedSharedPreferences:true));
  static const _key='void_v1';
  Future<Json> read() async {final raw=await _storage.read(key:_key);return raw==null?{}:object(jsonDecode(raw));}
  Future<void> write(Json value)=>_storage.write(key:_key,value:jsonEncode(value));
}
