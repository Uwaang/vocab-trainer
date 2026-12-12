import 'package:sembast_web/sembast_web.dart';

Future<Database> openLearningDatabase() => databaseFactoryWeb.openDatabase('vocab.db', version: 1);
