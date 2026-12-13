class DocumentModel {
  final String id;
  final String title;
  final String category;
  final String group;
  final String fileSize;
  final String date;
  final String? url;

  const DocumentModel({
    required this.id,
    required this.title,
    required this.category,
    required this.group,
    required this.fileSize,
    required this.date,
    this.url,
  });

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      group: json['group']?.toString() ?? json['type']?.toString() ?? '',
      fileSize: json['file_size']?.toString() ?? json['fileSize']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      url: json['url']?.toString() ?? json['file_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'group': group,
        'file_size': fileSize,
        'date': date,
        'url': url,
      };

  static const List<DocumentModel> demoDocuments = [
    DocumentModel(
      id: 'DOC-001',
      title: 'Voice of Cherai - Autumn Edition 2026',
      category: 'Quarterly Magazine',
      group: 'magazines',
      fileSize: '8.4 MB PDF',
      date: '15 Aug 2026',
    ),
    DocumentModel(
      id: 'DOC-002',
      title: 'Voice of Cherai - Summer Edition 2026',
      category: 'Quarterly Magazine',
      group: 'magazines',
      fileSize: '7.2 MB PDF',
      date: '10 May 2026',
    ),
    DocumentModel(
      id: 'DOC-003',
      title: 'Voice of Cherai - Annual Souvenir 2025',
      category: 'Special Edition',
      group: 'magazines',
      fileSize: '14.1 MB PDF',
      date: '20 Dec 2025',
    ),
    DocumentModel(
      id: 'DOC-004',
      title: 'Kerala CRZ Regulations Update 2026',
      category: 'Official Notification',
      group: 'circulars',
      fileSize: '2.1 MB PDF',
      date: '02 Aug 2026',
    ),
    DocumentModel(
      id: 'DOC-005',
      title: 'Ernakulam District Tourism Safety Guidelines',
      category: 'Safety Protocol',
      group: 'circulars',
      fileSize: '1.8 MB PDF',
      date: '14 Jun 2026',
    ),
    DocumentModel(
      id: 'DOC-006',
      title: 'Executive Committee Minutes - July 2026',
      category: 'Internal Minutes',
      group: 'minutes',
      fileSize: '1.1 MB PDF',
      date: '28 Jul 2026',
    ),
    DocumentModel(
      id: 'DOC-007',
      title: 'Annual General Body Meeting Minutes 2025',
      category: 'AGM Minutes',
      group: 'minutes',
      fileSize: '3.4 MB PDF',
      date: '18 Jun 2025',
    ),
    DocumentModel(
      id: 'DOC-008',
      title: 'Cherai Tourism Connect Official Constitution & By-Laws',
      category: 'Legal Governance',
      group: 'bylaws',
      fileSize: '4.5 MB PDF',
      date: '01 Jan 2024',
    ),
    DocumentModel(
      id: 'DOC-009',
      title: 'Member Resort Operations Code of Conduct',
      category: 'SOP Document',
      group: 'bylaws',
      fileSize: '2.8 MB PDF',
      date: '15 Feb 2024',
    ),
  ];
}
