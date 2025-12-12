import 'package:flutter/material.dart';

class DoctorCard extends StatelessWidget {
  final Map<String, dynamic> doctor;

  const DoctorCard({required this.doctor, super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: NetworkImage(doctor["image"]),
        ),
        title: Text(doctor["name"]),
        subtitle: Text(doctor["specialty"]),
      ),
    );
  }
}
