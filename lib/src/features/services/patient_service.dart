import 'package:donation/src/features/services/base_service.dart';
import 'package:donation/src/features/patient/models/patient.dart';
import 'package:donation/src/features/patient/models/patient_summary.dart';

/// Thrown when the server reports that a patient with the same name, blood
/// type, township and ward/village already exists (all must match). Carries
/// the matching record so the UI can show it and let the user decide whether
/// to add the patient anyway.
class DuplicatePatientException implements Exception {
  final Patient existing;
  final String message;

  /// Every record that may be this patient, the likeliest first, each with
  /// what tells two people apart.
  final List<PatientMatch> matches;

  DuplicatePatientException(
    this.existing,
    this.message, {
    List<PatientMatch>? matches,
  }) : matches = matches == null || matches.isEmpty
            ? [PatientMatch(patient: existing)]
            : matches;

  @override
  String toString() => message;
}

/// A patient record that may be the person being entered, with the donation
/// history that helps staff decide.
class PatientMatch {
  const PatientMatch({
    required this.patient,
    this.donationCount = 0,
    this.lastDonationDate,
    this.lastHospital,
    this.lastDisease,
  });

  final Patient patient;
  final int donationCount;

  /// As the server sends it: `yyyy-MM-dd HH:mm:ss`.
  final String? lastDonationDate;
  final String? lastHospital;
  final String? lastDisease;

  factory PatientMatch.fromJson(Map<String, dynamic> json) {
    final sent = json['donation_count'];
    final count =
        sent is int ? sent : int.tryParse(sent?.toString() ?? '') ?? 0;
    return PatientMatch(
      patient: Patient.fromJson({...json, 'donation_count': count}),
      donationCount: count,
      lastDonationDate: json['last_donation_date']?.toString(),
      lastHospital: json['last_hospital']?.toString(),
      lastDisease: json['last_disease']?.toString(),
    );
  }
}

/// What saving an edited patient did to the donations linked to the record.
class PatientUpdate {
  const PatientUpdate({
    required this.patient,
    this.donationsSynced = 0,
    this.donationsKept = 0,
  });

  final Patient patient;

  /// Donations that showed the old name or address and now show the new one.
  final int donationsSynced;

  /// Donations written with another address, left as they are.
  final int donationsKept;
}

class PatientService extends BaseService {
  /// Get paginated list of patients
  Future<Map<String, dynamic>> getPatients({
    int page = 0,
    int limit = 20,
    String q = '',
    String? gender,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page.toString(),
      'limit': limit.toString(),
      // Keep the first-created patient at the top of the list.
      'order': 'asc',
    };

    if (q.isNotEmpty) {
      queryParams['q'] = q;
    }
    if (gender != null && gender.isNotEmpty) {
      queryParams['gender'] = gender;
    }

    final response = await apiClient.get(
      '/patient/index',
      queryParameters: queryParams,
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = response.data;
      if (data['status'] == 'ok') {
        final List<dynamic> patientsJson = data['data'] ?? [];
        final List<Patient> patients = patientsJson
            .map((json) => Patient.fromJson(json))
            .toList();

        return {
          'patients': patients,
          'total': data['total'] ?? 0,
          'hasMore': data['hasMore'] ?? false,
          'page': data['page'] ?? page,
          'limit': data['limit'] ?? limit,
        };
      }
    }

    throw Exception('Failed to load patients');
  }

  /// The patients who received blood in [year], or in one [month] (1 to 12)
  /// of it.
  Future<PatientSummary> getPatientSummary({
    required int year,
    int? month,
  }) async {
    final response = await apiClient.get(
      '/patient/summary',
      queryParameters: {
        'year': year.toString(),
        if (month != null) 'month': month.toString(),
      },
    );

    if (response.statusCode == 200 && response.data is Map) {
      final data = Map<String, dynamic>.from(response.data as Map);
      if (data['status'] == 'ok' && data['data'] is Map) {
        return PatientSummary.fromJson(
          Map<String, dynamic>.from(data['data'] as Map),
        );
      }
    }

    throw Exception('Failed to load patient summary');
  }

  /// Get single patient by ID
  Future<Patient> getPatient(int id) async {
    final response = await apiClient.get(
      '/patient/view',
      queryParameters: {'id': id.toString()},
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = response.data;
      if (data['status'] == 'ok') {
        return Patient.fromJson(data['data']);
      }
    }

    throw Exception('Failed to load patient');
  }

  /// Create new patient.
  ///
  /// The server rejects a patient whose name + blood type + township +
  /// ward/village ALL match an existing record by returning
  /// `status: 'duplicate'`, which surfaces here as a
  /// [DuplicatePatientException]. Pass [force] = true to skip that guard and
  /// create the patient regardless (a genuinely different, same-named person).
  Future<Patient> createPatient(
    Map<String, dynamic> patientData, {
    bool force = false,
  }) async {
    final response = await apiClient.post(
      '/patient/create',
      data: {
        ...patientData,
        if (force) 'force': 1,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> data = response.data;
      if (data['status'] == 'ok') {
        return Patient.fromJson(data['data']);
      }
      if (data['status'] == 'duplicate') {
        final matches = data['matches'];
        throw DuplicatePatientException(
          Patient.fromJson(data['data']),
          (data['message'] as String?) ?? 'ဤလူနာ ရှိပြီးသား ဖြစ်နေပါသည်။',
          matches: [
            if (matches is List)
              for (final match in matches)
                if (match is Map)
                  PatientMatch.fromJson(Map<String, dynamic>.from(match)),
          ],
        );
      }
    }

    throw Exception('Failed to create patient');
  }

  /// Update existing patient
  Future<Patient> updatePatient(int id, Map<String, dynamic> patientData) async {
    return (await updatePatientAndReport(id, patientData)).patient;
  }

  /// Update a patient and say what happened to the linked donations: a new
  /// name or address reaches only the donations that showed the old one.
  Future<PatientUpdate> updatePatientAndReport(
    int id,
    Map<String, dynamic> patientData,
  ) async {
    final response = await apiClient.post(
      '/patient/update',
      queryParameters: {'id': id.toString()},
      data: patientData,
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = response.data;
      if (data['status'] == 'ok') {
        int count(dynamic value) =>
            value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
        return PatientUpdate(
          patient: Patient.fromJson(data['data']),
          donationsSynced: count(data['donations_synced']),
          donationsKept: count(data['donations_kept']),
        );
      }
    }

    throw Exception('Failed to update patient');
  }

  /// Delete patient
  Future<bool> deletePatient(int id) async {
    final response = await apiClient.post(
      '/patient/delete',
      queryParameters: {'id': id.toString()},
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = response.data;
      return data['status'] == 'ok';
    }

    return false;
  }

  /// Search patients for dropdown
  Future<List<Patient>> searchPatients(String query) async {
    final response = await apiClient.get(
      '/patient/search',
      queryParameters: {'q': query},
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = response.data;
      if (data['status'] == 'ok') {
        final List<dynamic> patientsJson = data['data'] ?? [];
        return patientsJson
            .map((json) => Patient.fromJson(json))
            .toList();
      }
    }

    return [];
  }
}
