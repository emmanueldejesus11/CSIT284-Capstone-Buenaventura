import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/announcement.dart';
import '../services/announcement_service.dart';
import '../widgets/announcement_card.dart';
import 'admin_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = AnnouncementService();
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      FirebaseMessaging.onMessage.listen((message) {
        final n = message.notification;
        if (n != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${n.title}: ${n.body}')),
          );
        }
      });
    }
  }

  void _openForm([Announcement? existing]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminScreen(existing: existing)),
    );
  }

  Future<void> _confirmDelete(Announcement a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: Text(a.title),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await _service.delete(a.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isAdmin ? 'Admin Mode' : 'School Announcements'),
        actions: [
          if (_isAdmin)
            IconButton(
              tooltip: 'Seed dummy data (use once)',
              icon: const Icon(Icons.cloud_upload),
              onPressed: _service.seed,
            ),
          GestureDetector(
            onLongPress: () => setState(() => _isAdmin = !_isAdmin),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Icon(Icons.campaign_outlined),
            ),
          ),
        ],
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
              onPressed: () => _openForm(),
              child: const Icon(Icons.add),
            )
          : null,
      body: StreamBuilder<List<Announcement>>(
        stream: _service.stream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return const Center(child: Text('No announcements yet'));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              final a = items[i];
              return AnnouncementCard(
                announcement: a,
                isAdmin: _isAdmin,
                onEdit: () => _openForm(a),
                onDelete: () => _confirmDelete(a),
              );
            },
          );
        },
      ),
    );
  }
}