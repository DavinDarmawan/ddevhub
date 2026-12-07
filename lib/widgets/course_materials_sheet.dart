import 'package:flutter/material.dart';
import '../models/material_model.dart';
import '../services/auth_service.dart';
import '../services/utb_sync_service.dart';

class CourseMaterialsSheet extends StatefulWidget {
  final String courseName;
  final String? courseCode;
  final List<CourseMaterial> materials;

  const CourseMaterialsSheet({
    super.key,
    required this.courseName,
    this.courseCode,
    required this.materials,
  });

  static Future<void> show(
    BuildContext context, {
    required String courseName,
    String? courseCode,
    required List<CourseMaterial> allMaterials,
  }) {
    final filtered = allMaterials.where((m) {
      if (courseCode != null && courseCode.isNotEmpty && m.courseCode.isNotEmpty) {
        return m.courseCode.toLowerCase() == courseCode.toLowerCase() ||
            m.courseName.toLowerCase().contains(courseName.toLowerCase());
      }
      return m.courseName.toLowerCase().contains(courseName.toLowerCase()) ||
          courseName.toLowerCase().contains(m.courseName.toLowerCase());
    }).toList();

    // Sort by session number
    filtered.sort((a, b) {
      final sA = int.tryParse(a.session) ?? 999;
      final sB = int.tryParse(b.session) ?? 999;
      return sA.compareTo(sB);
    });

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CourseMaterialsSheet(
        courseName: courseName,
        courseCode: courseCode,
        materials: filtered,
      ),
    );
  }

  @override
  State<CourseMaterialsSheet> createState() => _CourseMaterialsSheetState();
}

class _CourseMaterialsSheetState extends State<CourseMaterialsSheet> {
  final Set<int> _loadingIds = {};

  Widget _buildBadge(String ext, bool isLink) {
    Color bg;
    Color text;
    IconData icon;
    String label;

    if (isLink) {
      bg = const Color(0xFFECFDF5);
      text = const Color(0xFF059669);
      icon = Icons.link_rounded;
      label = 'LINK';
    } else {
      switch (ext.toLowerCase()) {
        case 'pdf':
          bg = const Color(0xFFFEF2F2);
          text = const Color(0xFFDC2626);
          icon = Icons.picture_as_pdf_rounded;
          label = 'PDF';
          break;
        case 'ppt':
        case 'pptx':
          bg = const Color(0xFFFFF7ED);
          text = const Color(0xFFEA580C);
          icon = Icons.slideshow_rounded;
          label = ext.toUpperCase();
          break;
        case 'doc':
        case 'docx':
          bg = const Color(0xFFEFF6FF);
          text = const Color(0xFF2563EB);
          icon = Icons.description_rounded;
          label = ext.toUpperCase();
          break;
        default:
          bg = const Color(0xFFF1F5F9);
          text = const Color(0xFF475569);
          icon = Icons.insert_drive_file_rounded;
          label = ext.isEmpty ? 'FILE' : ext.toUpperCase();
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: text),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleOpen(CourseMaterial material) async {
    setState(() => _loadingIds.add(material.studyId));
    try {
      final cookie = AuthService.currentUser?.utbCookie;
      await UtbSyncService.openOrDownloadMaterial(
        context: context,
        material: material,
        cookie: cookie,
      );
    } finally {
      if (mounted) {
        setState(() => _loadingIds.remove(material.studyId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.folder_shared_rounded,
                    color: Color(0xFF4F46E5),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.courseName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.materials.length} Materi & Modul Perkuliahan',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Body List
          if (widget.materials.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48, horizontal: 24),
              child: Column(
                children: [
                  Icon(Icons.folder_open_rounded, size: 48, color: Color(0xFFCBD5E1)),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada materi perkuliahan untuk mata kuliah ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: widget.materials.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final mat = widget.materials[index];
                  final isLoading = _loadingIds.contains(mat.studyId);

                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Pertemuan ${mat.session}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF4F46E5),
                                ),
                              ),
                            ),
                            _buildBadge(mat.fileExtension, mat.isLink),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          mat.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        if (mat.description.isNotEmpty && mat.description != mat.title) ...[
                          const SizedBox(height: 4),
                          Text(
                            mat.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.person_outline_rounded, size: 14, color: Color(0xFF94A3B8)),
                                const SizedBox(width: 4),
                                Text(
                                  mat.lecturerName,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            FilledButton.tonalIcon(
                              onPressed: isLoading ? null : () => _handleOpen(mat),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                backgroundColor: mat.isLink ? const Color(0xFFECFDF5) : const Color(0xFFEEF2FF),
                                foregroundColor: mat.isLink ? const Color(0xFF059669) : const Color(0xFF4F46E5),
                              ),
                              icon: isLoading
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Icon(
                                      mat.isLink ? Icons.open_in_new_rounded : Icons.download_rounded,
                                      size: 14,
                                    ),
                              label: Text(
                                mat.isLink ? 'Buka Link' : 'Buka Materi',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
