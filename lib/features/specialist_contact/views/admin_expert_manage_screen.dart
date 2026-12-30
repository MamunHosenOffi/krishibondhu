import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminExpertManageScreen extends StatefulWidget {
  final bool isBangla;
  const AdminExpertManageScreen({super.key, this.isBangla = true});

  @override
  State<AdminExpertManageScreen> createState() =>
      _AdminExpertManageScreenState();
}

class _AdminExpertManageScreenState extends State<AdminExpertManageScreen> {
  final _collection = FirebaseFirestore.instance.collection(
    'agriculture_experts',
  );

  void _openExpertForm({String? docId, Map<String, dynamic>? existing}) {
    final isBn = widget.isBangla;
    final nameCtrl = TextEditingController(
      text: (existing?['name'] ?? '').toString(),
    );
    final roleCtrl = TextEditingController(
      text: (existing?['designation'] ?? '').toString(),
    );
    final phoneCtrl = TextEditingController(
      text: (existing?['phone'] ?? '').toString(),
    );
    final emailCtrl = TextEditingController(
      text: (existing?['email'] ?? '').toString(),
    );
    final zillaCtrl = TextEditingController(
      text: (existing?['zilla'] ?? '').toString(),
    );
    final upazilaCtrl = TextEditingController(
      text: (existing?['upazila'] ?? '').toString(),
    );
    final addressCtrl = TextEditingController(
      text: (existing?['hospitalAddress'] ?? '').toString(),
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          docId == null
              ? (isBn ? 'নতুন কৃষি বিশেষজ্ঞ যোগ করুন' : 'Add Agri Expert')
              : (isBn ? 'বিশেষজ্ঞের তথ্য এডিট করুন' : 'Edit Agri Expert'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: isBn ? 'বিশেষজ্ঞের নাম *' : 'Expert Name *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roleCtrl,
                  decoration: InputDecoration(
                    labelText: isBn ? 'পদবি' : 'Designation',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: isBn ? 'মোবাইল নম্বর *' : 'Phone Number *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: isBn ? 'ইমেইল (Gmail)' : 'Email (Gmail)',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: zillaCtrl,
                  decoration: InputDecoration(
                    labelText: isBn ? 'জেলা *' : 'District (Zilla) *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: upazilaCtrl,
                  decoration: InputDecoration(
                    labelText: isBn ? 'উপজেলা' : 'Upazila',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addressCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: isBn
                        ? 'কৃষি হাসপাতালের ঠিকানা'
                        : 'Agri Hospital Address',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isBn ? 'বাতিল' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              final zilla = zillaCtrl.text.trim();
              if (name.isEmpty || phone.isEmpty || zilla.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isBn
                          ? 'নাম, মোবাইল নম্বর এবং জেলা আবশ্যক!'
                          : 'Name, phone and district are required!',
                    ),
                  ),
                );
                return;
              }

              final data = <String, dynamic>{
                'name': name,
                'designation': roleCtrl.text.trim(),
                'phone': phone,
                'email': emailCtrl.text.trim(),
                'zilla': zilla,
                'upazila': upazilaCtrl.text.trim(),
                'hospitalAddress': addressCtrl.text.trim(),
                'updatedAt': DateTime.now().toIso8601String(),
              };

              if (docId == null) {
                await _collection.add(data);
              } else {
                await _collection.doc(docId).update(data);
              }

              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isBn ? 'সেভ করুন' : 'Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteExpert(String docId) async {
    await _collection.doc(docId).delete();
  }

  @override
  Widget build(BuildContext context) {
    final isBn = widget.isBangla;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        title: Text(
          isBn ? 'কৃষি বিশেষজ্ঞ তালিকা (অ্যাডমিন)' : 'Manage Agri Experts',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        onPressed: () => _openExpertForm(),
        icon: const Icon(Icons.add),
        label: Text(isBn ? 'নতুন যোগ করুন' : 'Add Expert'),
      ),
      body: StreamBuilder(
        stream: _collection.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                isBn
                    ? 'Firestore Rules অনুমতি দিন (permission-denied)'
                    : 'Permission denied. Check Firestore Rules.',
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                isBn
                    ? 'এখনো কোনো বিশেষজ্ঞ যুক্ত করা হয়নি।'
                    : 'No experts added yet.',
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data();
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFCCFBF1),
                    child: Icon(Icons.support_agent, color: Color(0xFF0F766E)),
                  ),
                  title: Text(
                    (d['name'] ?? '').toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${d['designation'] ?? ''}\n'
                    '${d['upazila'] ?? ''}, ${d['zilla'] ?? ''}\n'
                    '${d['phone'] ?? ''} • ${d['email'] ?? ''}',
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () =>
                            _openExpertForm(docId: doc.id, existing: d),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteExpert(doc.id),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
