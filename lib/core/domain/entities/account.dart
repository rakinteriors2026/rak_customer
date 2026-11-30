class Account {
  const Account({
    required this.id,
    required this.phone,
    required this.displayName,
    required this.hasProjects,
    this.userName,
    this.email,
    this.admissionId,
    this.enquiryRefNo,
    this.projectStatus,
  });

  final String id;
  final String phone;
  final String displayName;
  final bool hasProjects;
  final String? userName;
  final String? email;
  final String? admissionId;
  final String? enquiryRefNo;
  final String? projectStatus;

  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.phone == phone &&
      other.displayName == displayName &&
      other.hasProjects == hasProjects &&
      other.userName == userName &&
      other.email == email &&
      other.admissionId == admissionId &&
      other.enquiryRefNo == enquiryRefNo &&
      other.projectStatus == projectStatus;

  @override
  int get hashCode => Object.hash(
    id,
    phone,
    displayName,
    hasProjects,
    userName,
    email,
    admissionId,
    enquiryRefNo,
    projectStatus,
  );
}
