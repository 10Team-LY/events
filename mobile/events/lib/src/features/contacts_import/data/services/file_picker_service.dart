import 'dart:convert';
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
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['vcf'],
    );

    if (file == null) {
      return null;
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      return [];
    }

    String content;
    try {
      content = utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      content = latin1.decode(bytes);
    }

    if (content.isEmpty) {
      return [];
    }

    return _vcfParser.parseVcfText(content);
  }
}
