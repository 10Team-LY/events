import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../../domain/models/import_contact_model.dart';
import 'vcf_parser_service.dart';

class FilePickerService {
  final VcfParserService _vcfParser;

  const FilePickerService({VcfParserService vcfParser = const VcfParserService()})
      : _vcfParser = vcfParser;

  /// Opens native file picker to select a .vcf file and parses it into contacts.
  /// Returns `null` if user cancelled.
  Future<List<ImportContactModel>?> pickAndParseVcf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['vcf'],
      allowMultiple: false,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.first;
    String content = '';

    if (file.bytes != null) {
      try {
        content = utf8.decode(file.bytes!, allowMalformed: true);
      } catch (_) {
        content = latin1.decode(file.bytes!);
      }
    } else if (file.path != null) {
      final f = File(file.path!);
      if (await f.exists()) {
        try {
          content = await f.readAsString();
        } catch (_) {
          final bytes = await f.readAsBytes();
          content = utf8.decode(bytes, allowMalformed: true);
        }
      }
    }

    if (content.isEmpty) {
      return [];
    }

    return _vcfParser.parseVcfText(content);
  }
}
