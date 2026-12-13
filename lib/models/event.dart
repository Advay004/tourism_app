class EventModel {
  final String id;
  final String title;
  final String date;
  final String time;
  final String location;
  final String category;
  final String seats;
  final String description;
  final bool isPast;
  final String attendees;
  final String? minutesUrl;

  const EventModel({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.location,
    required this.category,
    required this.seats,
    this.description = '',
    this.isPast = false,
    this.attendees = '',
    this.minutesUrl,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      location: json['location']?.toString() ?? json['venue']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      seats: json['seats']?.toString() ?? json['seats_left']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      isPast: json['is_past'] == true || json['isPast'] == true,
      attendees: json['attendees']?.toString() ?? '',
      minutesUrl: json['minutes_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'time': time,
        'location': location,
        'category': category,
        'seats': seats,
        'description': description,
        'is_past': isPast,
        'attendees': attendees,
        'minutes_url': minutesUrl,
      };

  static const List<EventModel> demoEvents = [
    EventModel(
      id: 'EVT-001',
      title: 'Cherai Tourism Annual Executive Conclave 2026',
      date: '28 SEP 2026',
      time: '10:00 AM - 04:00 PM',
      location: 'Grand Ballroom, Cherai Beach Resort',
      category: 'Executive Meeting',
      seats: '18 Seats Left',
      description:
          'Annual conclave of the executive committee and member resorts.',
    ),
    EventModel(
      id: 'EVT-002',
      title: 'Beach Cleanliness & Sustainable Eco-Drive',
      date: '15 OCT 2026',
      time: '06:30 AM - 09:30 AM',
      location: 'Cherai Main Beach Promenade',
      category: 'Social Drive',
      seats: 'Open Access',
      description:
          'Community cleanup drive with the local Grama Panchayat.',
    ),
    EventModel(
      id: 'EVT-003',
      title: 'Kerala Tourism Trade Fair & B2B Meetup',
      date: '12 NOV 2026',
      time: '09:00 AM - 06:00 PM',
      location: 'Muziris Heritage Center',
      category: 'B2B Trade',
      seats: '35 Seats Left',
      description:
          'B2B meetings with tour operators and tourism partners.',
    ),
    EventModel(
      id: 'EVT-004',
      title: 'Monsoon Tourism Promotional Campaign 2026',
      date: '10 JUL 2026',
      time: '09:00 AM',
      location: 'Cherai Beach',
      category: 'Promotion',
      seats: '',
      isPast: true,
      attendees: 'Attended by 48 Resort Members',
    ),
    EventModel(
      id: 'EVT-005',
      title: 'CRZ & Coastal Safety Workshop',
      date: '22 MAY 2026',
      time: '10:00 AM',
      location: 'Cherai Panchayat Hall',
      category: 'Workshop',
      seats: '',
      isPast: true,
      attendees: 'Attended by 62 Members',
    ),
  ];
}
