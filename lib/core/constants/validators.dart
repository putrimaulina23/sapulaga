class Validators {
  static String? name(String? v) {
    if (v == null || v.trim().length < 3) return 'Nama minimal 3 huruf';
    return null;
  }

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? phone(String? v) {
    if (!RegExp(r'^08\d{8,11}$').hasMatch(v?.trim() ?? '')) {
      return 'Nomor harus diawali 08 (10-13 angka)';
    }
    return null;
  }

  static String? loginPassword(String? v) {
    if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
    return null;
  }

  static String? newPassword(String? v) {
    if (v == null || v.length < 8) return 'Kata sandi minimal 8 karakter';
    return null;
  }
}
