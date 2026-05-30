class PlayerModel {
  final String id;
  final String name;

  PlayerModel({required this.id, required this.name});

  Map<String, dynamic> toMap() => {'id': id, 'name': name};

  factory PlayerModel.fromMap(Map<String, dynamic> m) =>
      PlayerModel(id: m['id'], name: m['name']);
}