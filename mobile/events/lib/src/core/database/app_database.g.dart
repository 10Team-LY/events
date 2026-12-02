// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $VenuesTableTable extends VenuesTable
    with TableInfo<$VenuesTableTable, LocalVenue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VenuesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mapsUrlMeta = const VerificationMeta(
    'mapsUrl',
  );
  @override
  late final GeneratedColumn<String> mapsUrl = GeneratedColumn<String>(
    'maps_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _capacityMeta = const VerificationMeta(
    'capacity',
  );
  @override
  late final GeneratedColumn<int> capacity = GeneratedColumn<int>(
    'capacity',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contactPhoneMeta = const VerificationMeta(
    'contactPhone',
  );
  @override
  late final GeneratedColumn<String> contactPhone = GeneratedColumn<String>(
    'contact_phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    address,
    city,
    latitude,
    longitude,
    mapsUrl,
    capacity,
    contactPhone,
    isActive,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'venues';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalVenue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('maps_url')) {
      context.handle(
        _mapsUrlMeta,
        mapsUrl.isAcceptableOrUnknown(data['maps_url']!, _mapsUrlMeta),
      );
    }
    if (data.containsKey('capacity')) {
      context.handle(
        _capacityMeta,
        capacity.isAcceptableOrUnknown(data['capacity']!, _capacityMeta),
      );
    }
    if (data.containsKey('contact_phone')) {
      context.handle(
        _contactPhoneMeta,
        contactPhone.isAcceptableOrUnknown(
          data['contact_phone']!,
          _contactPhoneMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalVenue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalVenue(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      city: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      mapsUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}maps_url'],
      )!,
      capacity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capacity'],
      ),
      contactPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_phone'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $VenuesTableTable createAlias(String alias) {
    return $VenuesTableTable(attachedDatabase, alias);
  }
}

class LocalVenue extends DataClass implements Insertable<LocalVenue> {
  final int id;
  final String name;
  final String description;
  final String address;
  final String city;
  final double? latitude;
  final double? longitude;
  final String mapsUrl;
  final int? capacity;
  final String contactPhone;
  final bool isActive;
  final int version;
  final DateTime? updatedAt;
  const LocalVenue({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.city,
    this.latitude,
    this.longitude,
    required this.mapsUrl,
    this.capacity,
    required this.contactPhone,
    required this.isActive,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['address'] = Variable<String>(address);
    map['city'] = Variable<String>(city);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    map['maps_url'] = Variable<String>(mapsUrl);
    if (!nullToAbsent || capacity != null) {
      map['capacity'] = Variable<int>(capacity);
    }
    map['contact_phone'] = Variable<String>(contactPhone);
    map['is_active'] = Variable<bool>(isActive);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  VenuesTableCompanion toCompanion(bool nullToAbsent) {
    return VenuesTableCompanion(
      id: Value(id),
      name: Value(name),
      description: Value(description),
      address: Value(address),
      city: Value(city),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      mapsUrl: Value(mapsUrl),
      capacity: capacity == null && nullToAbsent
          ? const Value.absent()
          : Value(capacity),
      contactPhone: Value(contactPhone),
      isActive: Value(isActive),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalVenue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalVenue(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      address: serializer.fromJson<String>(json['address']),
      city: serializer.fromJson<String>(json['city']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      mapsUrl: serializer.fromJson<String>(json['mapsUrl']),
      capacity: serializer.fromJson<int?>(json['capacity']),
      contactPhone: serializer.fromJson<String>(json['contactPhone']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'address': serializer.toJson<String>(address),
      'city': serializer.toJson<String>(city),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'mapsUrl': serializer.toJson<String>(mapsUrl),
      'capacity': serializer.toJson<int?>(capacity),
      'contactPhone': serializer.toJson<String>(contactPhone),
      'isActive': serializer.toJson<bool>(isActive),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalVenue copyWith({
    int? id,
    String? name,
    String? description,
    String? address,
    String? city,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    String? mapsUrl,
    Value<int?> capacity = const Value.absent(),
    String? contactPhone,
    bool? isActive,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalVenue(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    address: address ?? this.address,
    city: city ?? this.city,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    mapsUrl: mapsUrl ?? this.mapsUrl,
    capacity: capacity.present ? capacity.value : this.capacity,
    contactPhone: contactPhone ?? this.contactPhone,
    isActive: isActive ?? this.isActive,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalVenue copyWithCompanion(VenuesTableCompanion data) {
    return LocalVenue(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      address: data.address.present ? data.address.value : this.address,
      city: data.city.present ? data.city.value : this.city,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      mapsUrl: data.mapsUrl.present ? data.mapsUrl.value : this.mapsUrl,
      capacity: data.capacity.present ? data.capacity.value : this.capacity,
      contactPhone: data.contactPhone.present
          ? data.contactPhone.value
          : this.contactPhone,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalVenue(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('address: $address, ')
          ..write('city: $city, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('mapsUrl: $mapsUrl, ')
          ..write('capacity: $capacity, ')
          ..write('contactPhone: $contactPhone, ')
          ..write('isActive: $isActive, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    address,
    city,
    latitude,
    longitude,
    mapsUrl,
    capacity,
    contactPhone,
    isActive,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalVenue &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.address == this.address &&
          other.city == this.city &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.mapsUrl == this.mapsUrl &&
          other.capacity == this.capacity &&
          other.contactPhone == this.contactPhone &&
          other.isActive == this.isActive &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class VenuesTableCompanion extends UpdateCompanion<LocalVenue> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> description;
  final Value<String> address;
  final Value<String> city;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String> mapsUrl;
  final Value<int?> capacity;
  final Value<String> contactPhone;
  final Value<bool> isActive;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const VenuesTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.address = const Value.absent(),
    this.city = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.mapsUrl = const Value.absent(),
    this.capacity = const Value.absent(),
    this.contactPhone = const Value.absent(),
    this.isActive = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  VenuesTableCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.description = const Value.absent(),
    this.address = const Value.absent(),
    this.city = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.mapsUrl = const Value.absent(),
    this.capacity = const Value.absent(),
    this.contactPhone = const Value.absent(),
    this.isActive = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<LocalVenue> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? address,
    Expression<String>? city,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? mapsUrl,
    Expression<int>? capacity,
    Expression<String>? contactPhone,
    Expression<bool>? isActive,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (address != null) 'address': address,
      if (city != null) 'city': city,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (mapsUrl != null) 'maps_url': mapsUrl,
      if (capacity != null) 'capacity': capacity,
      if (contactPhone != null) 'contact_phone': contactPhone,
      if (isActive != null) 'is_active': isActive,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  VenuesTableCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? description,
    Value<String>? address,
    Value<String>? city,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String>? mapsUrl,
    Value<int?>? capacity,
    Value<String>? contactPhone,
    Value<bool>? isActive,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return VenuesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      address: address ?? this.address,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      capacity: capacity ?? this.capacity,
      contactPhone: contactPhone ?? this.contactPhone,
      isActive: isActive ?? this.isActive,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (mapsUrl.present) {
      map['maps_url'] = Variable<String>(mapsUrl.value);
    }
    if (capacity.present) {
      map['capacity'] = Variable<int>(capacity.value);
    }
    if (contactPhone.present) {
      map['contact_phone'] = Variable<String>(contactPhone.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VenuesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('address: $address, ')
          ..write('city: $city, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('mapsUrl: $mapsUrl, ')
          ..write('capacity: $capacity, ')
          ..write('contactPhone: $contactPhone, ')
          ..write('isActive: $isActive, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $EventsTableTable extends EventsTable
    with TableInfo<$EventsTableTable, LocalEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _organizerIdMeta = const VerificationMeta(
    'organizerId',
  );
  @override
  late final GeneratedColumn<int> organizerId = GeneratedColumn<int>(
    'organizer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endsAtMeta = const VerificationMeta('endsAt');
  @override
  late final GeneratedColumn<DateTime> endsAt = GeneratedColumn<DateTime>(
    'ends_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expectedGuestsMeta = const VerificationMeta(
    'expectedGuests',
  );
  @override
  late final GeneratedColumn<int> expectedGuests = GeneratedColumn<int>(
    'expected_guests',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _detailsChangedAfterInviteMeta =
      const VerificationMeta('detailsChangedAfterInvite');
  @override
  late final GeneratedColumn<bool> detailsChangedAfterInvite =
      GeneratedColumn<bool>(
        'details_changed_after_invite',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("details_changed_after_invite" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _cancelledAtMeta = const VerificationMeta(
    'cancelledAt',
  );
  @override
  late final GeneratedColumn<DateTime> cancelledAt = GeneratedColumn<DateTime>(
    'cancelled_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cancelReasonMeta = const VerificationMeta(
    'cancelReason',
  );
  @override
  late final GeneratedColumn<String> cancelReason = GeneratedColumn<String>(
    'cancel_reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _venueIdMeta = const VerificationMeta(
    'venueId',
  );
  @override
  late final GeneratedColumn<int> venueId = GeneratedColumn<int>(
    'venue_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _venueNameMeta = const VerificationMeta(
    'venueName',
  );
  @override
  late final GeneratedColumn<String> venueName = GeneratedColumn<String>(
    'venue_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _venueAddressMeta = const VerificationMeta(
    'venueAddress',
  );
  @override
  late final GeneratedColumn<String> venueAddress = GeneratedColumn<String>(
    'venue_address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('upcoming'),
  );
  static const VerificationMeta _accessModeMeta = const VerificationMeta(
    'accessMode',
  );
  @override
  late final GeneratedColumn<String> accessMode = GeneratedColumn<String>(
    'access_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('personal_invites'),
  );
  static const VerificationMeta _invitationConfigJsonMeta =
      const VerificationMeta('invitationConfigJson');
  @override
  late final GeneratedColumn<String> invitationConfigJson =
      GeneratedColumn<String>(
        'invitation_config_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('{}'),
      );
  static const VerificationMeta _totalGuestsMeta = const VerificationMeta(
    'totalGuests',
  );
  @override
  late final GeneratedColumn<int> totalGuests = GeneratedColumn<int>(
    'total_guests',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _confirmedGuestsMeta = const VerificationMeta(
    'confirmedGuests',
  );
  @override
  late final GeneratedColumn<int> confirmedGuests = GeneratedColumn<int>(
    'confirmed_guests',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _declinedGuestsMeta = const VerificationMeta(
    'declinedGuests',
  );
  @override
  late final GeneratedColumn<int> declinedGuests = GeneratedColumn<int>(
    'declined_guests',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _pendingGuestsMeta = const VerificationMeta(
    'pendingGuests',
  );
  @override
  late final GeneratedColumn<int> pendingGuests = GeneratedColumn<int>(
    'pending_guests',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _checkedInGuestsMeta = const VerificationMeta(
    'checkedInGuests',
  );
  @override
  late final GeneratedColumn<int> checkedInGuests = GeneratedColumn<int>(
    'checked_in_guests',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _confirmedPeopleMeta = const VerificationMeta(
    'confirmedPeople',
  );
  @override
  late final GeneratedColumn<int> confirmedPeople = GeneratedColumn<int>(
    'confirmed_people',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdByIdMeta = const VerificationMeta(
    'createdById',
  );
  @override
  late final GeneratedColumn<int> createdById = GeneratedColumn<int>(
    'created_by_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSupervisedMeta = const VerificationMeta(
    'isSupervised',
  );
  @override
  late final GeneratedColumn<bool> isSupervised = GeneratedColumn<bool>(
    'is_supervised',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_supervised" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    organizerId,
    title,
    description,
    date,
    endsAt,
    expectedGuests,
    detailsChangedAfterInvite,
    cancelledAt,
    cancelReason,
    venueId,
    venueName,
    venueAddress,
    isActive,
    status,
    accessMode,
    invitationConfigJson,
    totalGuests,
    confirmedGuests,
    declinedGuests,
    pendingGuests,
    checkedInGuests,
    confirmedPeople,
    createdById,
    isSupervised,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('organizer_id')) {
      context.handle(
        _organizerIdMeta,
        organizerId.isAcceptableOrUnknown(
          data['organizer_id']!,
          _organizerIdMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('ends_at')) {
      context.handle(
        _endsAtMeta,
        endsAt.isAcceptableOrUnknown(data['ends_at']!, _endsAtMeta),
      );
    }
    if (data.containsKey('expected_guests')) {
      context.handle(
        _expectedGuestsMeta,
        expectedGuests.isAcceptableOrUnknown(
          data['expected_guests']!,
          _expectedGuestsMeta,
        ),
      );
    }
    if (data.containsKey('details_changed_after_invite')) {
      context.handle(
        _detailsChangedAfterInviteMeta,
        detailsChangedAfterInvite.isAcceptableOrUnknown(
          data['details_changed_after_invite']!,
          _detailsChangedAfterInviteMeta,
        ),
      );
    }
    if (data.containsKey('cancelled_at')) {
      context.handle(
        _cancelledAtMeta,
        cancelledAt.isAcceptableOrUnknown(
          data['cancelled_at']!,
          _cancelledAtMeta,
        ),
      );
    }
    if (data.containsKey('cancel_reason')) {
      context.handle(
        _cancelReasonMeta,
        cancelReason.isAcceptableOrUnknown(
          data['cancel_reason']!,
          _cancelReasonMeta,
        ),
      );
    }
    if (data.containsKey('venue_id')) {
      context.handle(
        _venueIdMeta,
        venueId.isAcceptableOrUnknown(data['venue_id']!, _venueIdMeta),
      );
    }
    if (data.containsKey('venue_name')) {
      context.handle(
        _venueNameMeta,
        venueName.isAcceptableOrUnknown(data['venue_name']!, _venueNameMeta),
      );
    }
    if (data.containsKey('venue_address')) {
      context.handle(
        _venueAddressMeta,
        venueAddress.isAcceptableOrUnknown(
          data['venue_address']!,
          _venueAddressMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('access_mode')) {
      context.handle(
        _accessModeMeta,
        accessMode.isAcceptableOrUnknown(data['access_mode']!, _accessModeMeta),
      );
    }
    if (data.containsKey('invitation_config_json')) {
      context.handle(
        _invitationConfigJsonMeta,
        invitationConfigJson.isAcceptableOrUnknown(
          data['invitation_config_json']!,
          _invitationConfigJsonMeta,
        ),
      );
    }
    if (data.containsKey('total_guests')) {
      context.handle(
        _totalGuestsMeta,
        totalGuests.isAcceptableOrUnknown(
          data['total_guests']!,
          _totalGuestsMeta,
        ),
      );
    }
    if (data.containsKey('confirmed_guests')) {
      context.handle(
        _confirmedGuestsMeta,
        confirmedGuests.isAcceptableOrUnknown(
          data['confirmed_guests']!,
          _confirmedGuestsMeta,
        ),
      );
    }
    if (data.containsKey('declined_guests')) {
      context.handle(
        _declinedGuestsMeta,
        declinedGuests.isAcceptableOrUnknown(
          data['declined_guests']!,
          _declinedGuestsMeta,
        ),
      );
    }
    if (data.containsKey('pending_guests')) {
      context.handle(
        _pendingGuestsMeta,
        pendingGuests.isAcceptableOrUnknown(
          data['pending_guests']!,
          _pendingGuestsMeta,
        ),
      );
    }
    if (data.containsKey('checked_in_guests')) {
      context.handle(
        _checkedInGuestsMeta,
        checkedInGuests.isAcceptableOrUnknown(
          data['checked_in_guests']!,
          _checkedInGuestsMeta,
        ),
      );
    }
    if (data.containsKey('confirmed_people')) {
      context.handle(
        _confirmedPeopleMeta,
        confirmedPeople.isAcceptableOrUnknown(
          data['confirmed_people']!,
          _confirmedPeopleMeta,
        ),
      );
    }
    if (data.containsKey('created_by_id')) {
      context.handle(
        _createdByIdMeta,
        createdById.isAcceptableOrUnknown(
          data['created_by_id']!,
          _createdByIdMeta,
        ),
      );
    }
    if (data.containsKey('is_supervised')) {
      context.handle(
        _isSupervisedMeta,
        isSupervised.isAcceptableOrUnknown(
          data['is_supervised']!,
          _isSupervisedMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      organizerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}organizer_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      endsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ends_at'],
      ),
      expectedGuests: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_guests'],
      )!,
      detailsChangedAfterInvite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}details_changed_after_invite'],
      )!,
      cancelledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cancelled_at'],
      ),
      cancelReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cancel_reason'],
      )!,
      venueId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}venue_id'],
      ),
      venueName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}venue_name'],
      )!,
      venueAddress: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}venue_address'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      accessMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}access_mode'],
      )!,
      invitationConfigJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invitation_config_json'],
      )!,
      totalGuests: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_guests'],
      )!,
      confirmedGuests: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confirmed_guests'],
      )!,
      declinedGuests: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}declined_guests'],
      )!,
      pendingGuests: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pending_guests'],
      )!,
      checkedInGuests: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}checked_in_guests'],
      )!,
      confirmedPeople: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confirmed_people'],
      )!,
      createdById: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_by_id'],
      ),
      isSupervised: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_supervised'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $EventsTableTable createAlias(String alias) {
    return $EventsTableTable(attachedDatabase, alias);
  }
}

class LocalEvent extends DataClass implements Insertable<LocalEvent> {
  final int id;
  final int? organizerId;
  final String title;
  final String description;
  final DateTime date;
  final DateTime? endsAt;
  final int expectedGuests;
  final bool detailsChangedAfterInvite;
  final DateTime? cancelledAt;
  final String cancelReason;
  final int? venueId;
  final String venueName;
  final String venueAddress;
  final bool isActive;
  final String status;
  final String accessMode;
  final String invitationConfigJson;
  final int totalGuests;
  final int confirmedGuests;
  final int declinedGuests;
  final int pendingGuests;
  final int checkedInGuests;
  final int confirmedPeople;
  final int? createdById;
  final bool isSupervised;
  final int version;
  final DateTime? updatedAt;
  const LocalEvent({
    required this.id,
    this.organizerId,
    required this.title,
    required this.description,
    required this.date,
    this.endsAt,
    required this.expectedGuests,
    required this.detailsChangedAfterInvite,
    this.cancelledAt,
    required this.cancelReason,
    this.venueId,
    required this.venueName,
    required this.venueAddress,
    required this.isActive,
    required this.status,
    required this.accessMode,
    required this.invitationConfigJson,
    required this.totalGuests,
    required this.confirmedGuests,
    required this.declinedGuests,
    required this.pendingGuests,
    required this.checkedInGuests,
    required this.confirmedPeople,
    this.createdById,
    required this.isSupervised,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || organizerId != null) {
      map['organizer_id'] = Variable<int>(organizerId);
    }
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || endsAt != null) {
      map['ends_at'] = Variable<DateTime>(endsAt);
    }
    map['expected_guests'] = Variable<int>(expectedGuests);
    map['details_changed_after_invite'] = Variable<bool>(
      detailsChangedAfterInvite,
    );
    if (!nullToAbsent || cancelledAt != null) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt);
    }
    map['cancel_reason'] = Variable<String>(cancelReason);
    if (!nullToAbsent || venueId != null) {
      map['venue_id'] = Variable<int>(venueId);
    }
    map['venue_name'] = Variable<String>(venueName);
    map['venue_address'] = Variable<String>(venueAddress);
    map['is_active'] = Variable<bool>(isActive);
    map['status'] = Variable<String>(status);
    map['access_mode'] = Variable<String>(accessMode);
    map['invitation_config_json'] = Variable<String>(invitationConfigJson);
    map['total_guests'] = Variable<int>(totalGuests);
    map['confirmed_guests'] = Variable<int>(confirmedGuests);
    map['declined_guests'] = Variable<int>(declinedGuests);
    map['pending_guests'] = Variable<int>(pendingGuests);
    map['checked_in_guests'] = Variable<int>(checkedInGuests);
    map['confirmed_people'] = Variable<int>(confirmedPeople);
    if (!nullToAbsent || createdById != null) {
      map['created_by_id'] = Variable<int>(createdById);
    }
    map['is_supervised'] = Variable<bool>(isSupervised);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  EventsTableCompanion toCompanion(bool nullToAbsent) {
    return EventsTableCompanion(
      id: Value(id),
      organizerId: organizerId == null && nullToAbsent
          ? const Value.absent()
          : Value(organizerId),
      title: Value(title),
      description: Value(description),
      date: Value(date),
      endsAt: endsAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endsAt),
      expectedGuests: Value(expectedGuests),
      detailsChangedAfterInvite: Value(detailsChangedAfterInvite),
      cancelledAt: cancelledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(cancelledAt),
      cancelReason: Value(cancelReason),
      venueId: venueId == null && nullToAbsent
          ? const Value.absent()
          : Value(venueId),
      venueName: Value(venueName),
      venueAddress: Value(venueAddress),
      isActive: Value(isActive),
      status: Value(status),
      accessMode: Value(accessMode),
      invitationConfigJson: Value(invitationConfigJson),
      totalGuests: Value(totalGuests),
      confirmedGuests: Value(confirmedGuests),
      declinedGuests: Value(declinedGuests),
      pendingGuests: Value(pendingGuests),
      checkedInGuests: Value(checkedInGuests),
      confirmedPeople: Value(confirmedPeople),
      createdById: createdById == null && nullToAbsent
          ? const Value.absent()
          : Value(createdById),
      isSupervised: Value(isSupervised),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEvent(
      id: serializer.fromJson<int>(json['id']),
      organizerId: serializer.fromJson<int?>(json['organizerId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      date: serializer.fromJson<DateTime>(json['date']),
      endsAt: serializer.fromJson<DateTime?>(json['endsAt']),
      expectedGuests: serializer.fromJson<int>(json['expectedGuests']),
      detailsChangedAfterInvite: serializer.fromJson<bool>(
        json['detailsChangedAfterInvite'],
      ),
      cancelledAt: serializer.fromJson<DateTime?>(json['cancelledAt']),
      cancelReason: serializer.fromJson<String>(json['cancelReason']),
      venueId: serializer.fromJson<int?>(json['venueId']),
      venueName: serializer.fromJson<String>(json['venueName']),
      venueAddress: serializer.fromJson<String>(json['venueAddress']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      status: serializer.fromJson<String>(json['status']),
      accessMode: serializer.fromJson<String>(json['accessMode']),
      invitationConfigJson: serializer.fromJson<String>(
        json['invitationConfigJson'],
      ),
      totalGuests: serializer.fromJson<int>(json['totalGuests']),
      confirmedGuests: serializer.fromJson<int>(json['confirmedGuests']),
      declinedGuests: serializer.fromJson<int>(json['declinedGuests']),
      pendingGuests: serializer.fromJson<int>(json['pendingGuests']),
      checkedInGuests: serializer.fromJson<int>(json['checkedInGuests']),
      confirmedPeople: serializer.fromJson<int>(json['confirmedPeople']),
      createdById: serializer.fromJson<int?>(json['createdById']),
      isSupervised: serializer.fromJson<bool>(json['isSupervised']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'organizerId': serializer.toJson<int?>(organizerId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'date': serializer.toJson<DateTime>(date),
      'endsAt': serializer.toJson<DateTime?>(endsAt),
      'expectedGuests': serializer.toJson<int>(expectedGuests),
      'detailsChangedAfterInvite': serializer.toJson<bool>(
        detailsChangedAfterInvite,
      ),
      'cancelledAt': serializer.toJson<DateTime?>(cancelledAt),
      'cancelReason': serializer.toJson<String>(cancelReason),
      'venueId': serializer.toJson<int?>(venueId),
      'venueName': serializer.toJson<String>(venueName),
      'venueAddress': serializer.toJson<String>(venueAddress),
      'isActive': serializer.toJson<bool>(isActive),
      'status': serializer.toJson<String>(status),
      'accessMode': serializer.toJson<String>(accessMode),
      'invitationConfigJson': serializer.toJson<String>(invitationConfigJson),
      'totalGuests': serializer.toJson<int>(totalGuests),
      'confirmedGuests': serializer.toJson<int>(confirmedGuests),
      'declinedGuests': serializer.toJson<int>(declinedGuests),
      'pendingGuests': serializer.toJson<int>(pendingGuests),
      'checkedInGuests': serializer.toJson<int>(checkedInGuests),
      'confirmedPeople': serializer.toJson<int>(confirmedPeople),
      'createdById': serializer.toJson<int?>(createdById),
      'isSupervised': serializer.toJson<bool>(isSupervised),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalEvent copyWith({
    int? id,
    Value<int?> organizerId = const Value.absent(),
    String? title,
    String? description,
    DateTime? date,
    Value<DateTime?> endsAt = const Value.absent(),
    int? expectedGuests,
    bool? detailsChangedAfterInvite,
    Value<DateTime?> cancelledAt = const Value.absent(),
    String? cancelReason,
    Value<int?> venueId = const Value.absent(),
    String? venueName,
    String? venueAddress,
    bool? isActive,
    String? status,
    String? accessMode,
    String? invitationConfigJson,
    int? totalGuests,
    int? confirmedGuests,
    int? declinedGuests,
    int? pendingGuests,
    int? checkedInGuests,
    int? confirmedPeople,
    Value<int?> createdById = const Value.absent(),
    bool? isSupervised,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalEvent(
    id: id ?? this.id,
    organizerId: organizerId.present ? organizerId.value : this.organizerId,
    title: title ?? this.title,
    description: description ?? this.description,
    date: date ?? this.date,
    endsAt: endsAt.present ? endsAt.value : this.endsAt,
    expectedGuests: expectedGuests ?? this.expectedGuests,
    detailsChangedAfterInvite:
        detailsChangedAfterInvite ?? this.detailsChangedAfterInvite,
    cancelledAt: cancelledAt.present ? cancelledAt.value : this.cancelledAt,
    cancelReason: cancelReason ?? this.cancelReason,
    venueId: venueId.present ? venueId.value : this.venueId,
    venueName: venueName ?? this.venueName,
    venueAddress: venueAddress ?? this.venueAddress,
    isActive: isActive ?? this.isActive,
    status: status ?? this.status,
    accessMode: accessMode ?? this.accessMode,
    invitationConfigJson: invitationConfigJson ?? this.invitationConfigJson,
    totalGuests: totalGuests ?? this.totalGuests,
    confirmedGuests: confirmedGuests ?? this.confirmedGuests,
    declinedGuests: declinedGuests ?? this.declinedGuests,
    pendingGuests: pendingGuests ?? this.pendingGuests,
    checkedInGuests: checkedInGuests ?? this.checkedInGuests,
    confirmedPeople: confirmedPeople ?? this.confirmedPeople,
    createdById: createdById.present ? createdById.value : this.createdById,
    isSupervised: isSupervised ?? this.isSupervised,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalEvent copyWithCompanion(EventsTableCompanion data) {
    return LocalEvent(
      id: data.id.present ? data.id.value : this.id,
      organizerId: data.organizerId.present
          ? data.organizerId.value
          : this.organizerId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      date: data.date.present ? data.date.value : this.date,
      endsAt: data.endsAt.present ? data.endsAt.value : this.endsAt,
      expectedGuests: data.expectedGuests.present
          ? data.expectedGuests.value
          : this.expectedGuests,
      detailsChangedAfterInvite: data.detailsChangedAfterInvite.present
          ? data.detailsChangedAfterInvite.value
          : this.detailsChangedAfterInvite,
      cancelledAt: data.cancelledAt.present
          ? data.cancelledAt.value
          : this.cancelledAt,
      cancelReason: data.cancelReason.present
          ? data.cancelReason.value
          : this.cancelReason,
      venueId: data.venueId.present ? data.venueId.value : this.venueId,
      venueName: data.venueName.present ? data.venueName.value : this.venueName,
      venueAddress: data.venueAddress.present
          ? data.venueAddress.value
          : this.venueAddress,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      status: data.status.present ? data.status.value : this.status,
      accessMode: data.accessMode.present
          ? data.accessMode.value
          : this.accessMode,
      invitationConfigJson: data.invitationConfigJson.present
          ? data.invitationConfigJson.value
          : this.invitationConfigJson,
      totalGuests: data.totalGuests.present
          ? data.totalGuests.value
          : this.totalGuests,
      confirmedGuests: data.confirmedGuests.present
          ? data.confirmedGuests.value
          : this.confirmedGuests,
      declinedGuests: data.declinedGuests.present
          ? data.declinedGuests.value
          : this.declinedGuests,
      pendingGuests: data.pendingGuests.present
          ? data.pendingGuests.value
          : this.pendingGuests,
      checkedInGuests: data.checkedInGuests.present
          ? data.checkedInGuests.value
          : this.checkedInGuests,
      confirmedPeople: data.confirmedPeople.present
          ? data.confirmedPeople.value
          : this.confirmedPeople,
      createdById: data.createdById.present
          ? data.createdById.value
          : this.createdById,
      isSupervised: data.isSupervised.present
          ? data.isSupervised.value
          : this.isSupervised,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEvent(')
          ..write('id: $id, ')
          ..write('organizerId: $organizerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('date: $date, ')
          ..write('endsAt: $endsAt, ')
          ..write('expectedGuests: $expectedGuests, ')
          ..write('detailsChangedAfterInvite: $detailsChangedAfterInvite, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('cancelReason: $cancelReason, ')
          ..write('venueId: $venueId, ')
          ..write('venueName: $venueName, ')
          ..write('venueAddress: $venueAddress, ')
          ..write('isActive: $isActive, ')
          ..write('status: $status, ')
          ..write('accessMode: $accessMode, ')
          ..write('invitationConfigJson: $invitationConfigJson, ')
          ..write('totalGuests: $totalGuests, ')
          ..write('confirmedGuests: $confirmedGuests, ')
          ..write('declinedGuests: $declinedGuests, ')
          ..write('pendingGuests: $pendingGuests, ')
          ..write('checkedInGuests: $checkedInGuests, ')
          ..write('confirmedPeople: $confirmedPeople, ')
          ..write('createdById: $createdById, ')
          ..write('isSupervised: $isSupervised, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    organizerId,
    title,
    description,
    date,
    endsAt,
    expectedGuests,
    detailsChangedAfterInvite,
    cancelledAt,
    cancelReason,
    venueId,
    venueName,
    venueAddress,
    isActive,
    status,
    accessMode,
    invitationConfigJson,
    totalGuests,
    confirmedGuests,
    declinedGuests,
    pendingGuests,
    checkedInGuests,
    confirmedPeople,
    createdById,
    isSupervised,
    version,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEvent &&
          other.id == this.id &&
          other.organizerId == this.organizerId &&
          other.title == this.title &&
          other.description == this.description &&
          other.date == this.date &&
          other.endsAt == this.endsAt &&
          other.expectedGuests == this.expectedGuests &&
          other.detailsChangedAfterInvite == this.detailsChangedAfterInvite &&
          other.cancelledAt == this.cancelledAt &&
          other.cancelReason == this.cancelReason &&
          other.venueId == this.venueId &&
          other.venueName == this.venueName &&
          other.venueAddress == this.venueAddress &&
          other.isActive == this.isActive &&
          other.status == this.status &&
          other.accessMode == this.accessMode &&
          other.invitationConfigJson == this.invitationConfigJson &&
          other.totalGuests == this.totalGuests &&
          other.confirmedGuests == this.confirmedGuests &&
          other.declinedGuests == this.declinedGuests &&
          other.pendingGuests == this.pendingGuests &&
          other.checkedInGuests == this.checkedInGuests &&
          other.confirmedPeople == this.confirmedPeople &&
          other.createdById == this.createdById &&
          other.isSupervised == this.isSupervised &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class EventsTableCompanion extends UpdateCompanion<LocalEvent> {
  final Value<int> id;
  final Value<int?> organizerId;
  final Value<String> title;
  final Value<String> description;
  final Value<DateTime> date;
  final Value<DateTime?> endsAt;
  final Value<int> expectedGuests;
  final Value<bool> detailsChangedAfterInvite;
  final Value<DateTime?> cancelledAt;
  final Value<String> cancelReason;
  final Value<int?> venueId;
  final Value<String> venueName;
  final Value<String> venueAddress;
  final Value<bool> isActive;
  final Value<String> status;
  final Value<String> accessMode;
  final Value<String> invitationConfigJson;
  final Value<int> totalGuests;
  final Value<int> confirmedGuests;
  final Value<int> declinedGuests;
  final Value<int> pendingGuests;
  final Value<int> checkedInGuests;
  final Value<int> confirmedPeople;
  final Value<int?> createdById;
  final Value<bool> isSupervised;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const EventsTableCompanion({
    this.id = const Value.absent(),
    this.organizerId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.date = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.expectedGuests = const Value.absent(),
    this.detailsChangedAfterInvite = const Value.absent(),
    this.cancelledAt = const Value.absent(),
    this.cancelReason = const Value.absent(),
    this.venueId = const Value.absent(),
    this.venueName = const Value.absent(),
    this.venueAddress = const Value.absent(),
    this.isActive = const Value.absent(),
    this.status = const Value.absent(),
    this.accessMode = const Value.absent(),
    this.invitationConfigJson = const Value.absent(),
    this.totalGuests = const Value.absent(),
    this.confirmedGuests = const Value.absent(),
    this.declinedGuests = const Value.absent(),
    this.pendingGuests = const Value.absent(),
    this.checkedInGuests = const Value.absent(),
    this.confirmedPeople = const Value.absent(),
    this.createdById = const Value.absent(),
    this.isSupervised = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EventsTableCompanion.insert({
    this.id = const Value.absent(),
    this.organizerId = const Value.absent(),
    required String title,
    this.description = const Value.absent(),
    required DateTime date,
    this.endsAt = const Value.absent(),
    this.expectedGuests = const Value.absent(),
    this.detailsChangedAfterInvite = const Value.absent(),
    this.cancelledAt = const Value.absent(),
    this.cancelReason = const Value.absent(),
    this.venueId = const Value.absent(),
    this.venueName = const Value.absent(),
    this.venueAddress = const Value.absent(),
    this.isActive = const Value.absent(),
    this.status = const Value.absent(),
    this.accessMode = const Value.absent(),
    this.invitationConfigJson = const Value.absent(),
    this.totalGuests = const Value.absent(),
    this.confirmedGuests = const Value.absent(),
    this.declinedGuests = const Value.absent(),
    this.pendingGuests = const Value.absent(),
    this.checkedInGuests = const Value.absent(),
    this.confirmedPeople = const Value.absent(),
    this.createdById = const Value.absent(),
    this.isSupervised = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : title = Value(title),
       date = Value(date);
  static Insertable<LocalEvent> custom({
    Expression<int>? id,
    Expression<int>? organizerId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<DateTime>? date,
    Expression<DateTime>? endsAt,
    Expression<int>? expectedGuests,
    Expression<bool>? detailsChangedAfterInvite,
    Expression<DateTime>? cancelledAt,
    Expression<String>? cancelReason,
    Expression<int>? venueId,
    Expression<String>? venueName,
    Expression<String>? venueAddress,
    Expression<bool>? isActive,
    Expression<String>? status,
    Expression<String>? accessMode,
    Expression<String>? invitationConfigJson,
    Expression<int>? totalGuests,
    Expression<int>? confirmedGuests,
    Expression<int>? declinedGuests,
    Expression<int>? pendingGuests,
    Expression<int>? checkedInGuests,
    Expression<int>? confirmedPeople,
    Expression<int>? createdById,
    Expression<bool>? isSupervised,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (organizerId != null) 'organizer_id': organizerId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (date != null) 'date': date,
      if (endsAt != null) 'ends_at': endsAt,
      if (expectedGuests != null) 'expected_guests': expectedGuests,
      if (detailsChangedAfterInvite != null)
        'details_changed_after_invite': detailsChangedAfterInvite,
      if (cancelledAt != null) 'cancelled_at': cancelledAt,
      if (cancelReason != null) 'cancel_reason': cancelReason,
      if (venueId != null) 'venue_id': venueId,
      if (venueName != null) 'venue_name': venueName,
      if (venueAddress != null) 'venue_address': venueAddress,
      if (isActive != null) 'is_active': isActive,
      if (status != null) 'status': status,
      if (accessMode != null) 'access_mode': accessMode,
      if (invitationConfigJson != null)
        'invitation_config_json': invitationConfigJson,
      if (totalGuests != null) 'total_guests': totalGuests,
      if (confirmedGuests != null) 'confirmed_guests': confirmedGuests,
      if (declinedGuests != null) 'declined_guests': declinedGuests,
      if (pendingGuests != null) 'pending_guests': pendingGuests,
      if (checkedInGuests != null) 'checked_in_guests': checkedInGuests,
      if (confirmedPeople != null) 'confirmed_people': confirmedPeople,
      if (createdById != null) 'created_by_id': createdById,
      if (isSupervised != null) 'is_supervised': isSupervised,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EventsTableCompanion copyWith({
    Value<int>? id,
    Value<int?>? organizerId,
    Value<String>? title,
    Value<String>? description,
    Value<DateTime>? date,
    Value<DateTime?>? endsAt,
    Value<int>? expectedGuests,
    Value<bool>? detailsChangedAfterInvite,
    Value<DateTime?>? cancelledAt,
    Value<String>? cancelReason,
    Value<int?>? venueId,
    Value<String>? venueName,
    Value<String>? venueAddress,
    Value<bool>? isActive,
    Value<String>? status,
    Value<String>? accessMode,
    Value<String>? invitationConfigJson,
    Value<int>? totalGuests,
    Value<int>? confirmedGuests,
    Value<int>? declinedGuests,
    Value<int>? pendingGuests,
    Value<int>? checkedInGuests,
    Value<int>? confirmedPeople,
    Value<int?>? createdById,
    Value<bool>? isSupervised,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return EventsTableCompanion(
      id: id ?? this.id,
      organizerId: organizerId ?? this.organizerId,
      title: title ?? this.title,
      description: description ?? this.description,
      date: date ?? this.date,
      endsAt: endsAt ?? this.endsAt,
      expectedGuests: expectedGuests ?? this.expectedGuests,
      detailsChangedAfterInvite:
          detailsChangedAfterInvite ?? this.detailsChangedAfterInvite,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelReason: cancelReason ?? this.cancelReason,
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      venueAddress: venueAddress ?? this.venueAddress,
      isActive: isActive ?? this.isActive,
      status: status ?? this.status,
      accessMode: accessMode ?? this.accessMode,
      invitationConfigJson: invitationConfigJson ?? this.invitationConfigJson,
      totalGuests: totalGuests ?? this.totalGuests,
      confirmedGuests: confirmedGuests ?? this.confirmedGuests,
      declinedGuests: declinedGuests ?? this.declinedGuests,
      pendingGuests: pendingGuests ?? this.pendingGuests,
      checkedInGuests: checkedInGuests ?? this.checkedInGuests,
      confirmedPeople: confirmedPeople ?? this.confirmedPeople,
      createdById: createdById ?? this.createdById,
      isSupervised: isSupervised ?? this.isSupervised,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (organizerId.present) {
      map['organizer_id'] = Variable<int>(organizerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (endsAt.present) {
      map['ends_at'] = Variable<DateTime>(endsAt.value);
    }
    if (expectedGuests.present) {
      map['expected_guests'] = Variable<int>(expectedGuests.value);
    }
    if (detailsChangedAfterInvite.present) {
      map['details_changed_after_invite'] = Variable<bool>(
        detailsChangedAfterInvite.value,
      );
    }
    if (cancelledAt.present) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt.value);
    }
    if (cancelReason.present) {
      map['cancel_reason'] = Variable<String>(cancelReason.value);
    }
    if (venueId.present) {
      map['venue_id'] = Variable<int>(venueId.value);
    }
    if (venueName.present) {
      map['venue_name'] = Variable<String>(venueName.value);
    }
    if (venueAddress.present) {
      map['venue_address'] = Variable<String>(venueAddress.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (accessMode.present) {
      map['access_mode'] = Variable<String>(accessMode.value);
    }
    if (invitationConfigJson.present) {
      map['invitation_config_json'] = Variable<String>(
        invitationConfigJson.value,
      );
    }
    if (totalGuests.present) {
      map['total_guests'] = Variable<int>(totalGuests.value);
    }
    if (confirmedGuests.present) {
      map['confirmed_guests'] = Variable<int>(confirmedGuests.value);
    }
    if (declinedGuests.present) {
      map['declined_guests'] = Variable<int>(declinedGuests.value);
    }
    if (pendingGuests.present) {
      map['pending_guests'] = Variable<int>(pendingGuests.value);
    }
    if (checkedInGuests.present) {
      map['checked_in_guests'] = Variable<int>(checkedInGuests.value);
    }
    if (confirmedPeople.present) {
      map['confirmed_people'] = Variable<int>(confirmedPeople.value);
    }
    if (createdById.present) {
      map['created_by_id'] = Variable<int>(createdById.value);
    }
    if (isSupervised.present) {
      map['is_supervised'] = Variable<bool>(isSupervised.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventsTableCompanion(')
          ..write('id: $id, ')
          ..write('organizerId: $organizerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('date: $date, ')
          ..write('endsAt: $endsAt, ')
          ..write('expectedGuests: $expectedGuests, ')
          ..write('detailsChangedAfterInvite: $detailsChangedAfterInvite, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('cancelReason: $cancelReason, ')
          ..write('venueId: $venueId, ')
          ..write('venueName: $venueName, ')
          ..write('venueAddress: $venueAddress, ')
          ..write('isActive: $isActive, ')
          ..write('status: $status, ')
          ..write('accessMode: $accessMode, ')
          ..write('invitationConfigJson: $invitationConfigJson, ')
          ..write('totalGuests: $totalGuests, ')
          ..write('confirmedGuests: $confirmedGuests, ')
          ..write('declinedGuests: $declinedGuests, ')
          ..write('pendingGuests: $pendingGuests, ')
          ..write('checkedInGuests: $checkedInGuests, ')
          ..write('confirmedPeople: $confirmedPeople, ')
          ..write('createdById: $createdById, ')
          ..write('isSupervised: $isSupervised, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $TablesTableTable extends TablesTable
    with TableInfo<$TablesTableTable, LocalTable> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TablesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tableNumberMeta = const VerificationMeta(
    'tableNumber',
  );
  @override
  late final GeneratedColumn<String> tableNumber = GeneratedColumn<String>(
    'table_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capacityMeta = const VerificationMeta(
    'capacity',
  );
  @override
  late final GeneratedColumn<int> capacity = GeneratedColumn<int>(
    'capacity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(8),
  );
  static const VerificationMeta _seatedCountMeta = const VerificationMeta(
    'seatedCount',
  );
  @override
  late final GeneratedColumn<int> seatedCount = GeneratedColumn<int>(
    'seated_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    tableNumber,
    capacity,
    seatedCount,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tables';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTable> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('table_number')) {
      context.handle(
        _tableNumberMeta,
        tableNumber.isAcceptableOrUnknown(
          data['table_number']!,
          _tableNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tableNumberMeta);
    }
    if (data.containsKey('capacity')) {
      context.handle(
        _capacityMeta,
        capacity.isAcceptableOrUnknown(data['capacity']!, _capacityMeta),
      );
    }
    if (data.containsKey('seated_count')) {
      context.handle(
        _seatedCountMeta,
        seatedCount.isAcceptableOrUnknown(
          data['seated_count']!,
          _seatedCountMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTable map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTable(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      tableNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}table_number'],
      )!,
      capacity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capacity'],
      )!,
      seatedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seated_count'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $TablesTableTable createAlias(String alias) {
    return $TablesTableTable(attachedDatabase, alias);
  }
}

class LocalTable extends DataClass implements Insertable<LocalTable> {
  final int id;
  final int eventId;
  final String tableNumber;
  final int capacity;
  final int seatedCount;
  final int version;
  final DateTime? updatedAt;
  const LocalTable({
    required this.id,
    required this.eventId,
    required this.tableNumber,
    required this.capacity,
    required this.seatedCount,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<int>(eventId);
    map['table_number'] = Variable<String>(tableNumber);
    map['capacity'] = Variable<int>(capacity);
    map['seated_count'] = Variable<int>(seatedCount);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  TablesTableCompanion toCompanion(bool nullToAbsent) {
    return TablesTableCompanion(
      id: Value(id),
      eventId: Value(eventId),
      tableNumber: Value(tableNumber),
      capacity: Value(capacity),
      seatedCount: Value(seatedCount),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalTable.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTable(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<int>(json['eventId']),
      tableNumber: serializer.fromJson<String>(json['tableNumber']),
      capacity: serializer.fromJson<int>(json['capacity']),
      seatedCount: serializer.fromJson<int>(json['seatedCount']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<int>(eventId),
      'tableNumber': serializer.toJson<String>(tableNumber),
      'capacity': serializer.toJson<int>(capacity),
      'seatedCount': serializer.toJson<int>(seatedCount),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalTable copyWith({
    int? id,
    int? eventId,
    String? tableNumber,
    int? capacity,
    int? seatedCount,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalTable(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    tableNumber: tableNumber ?? this.tableNumber,
    capacity: capacity ?? this.capacity,
    seatedCount: seatedCount ?? this.seatedCount,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalTable copyWithCompanion(TablesTableCompanion data) {
    return LocalTable(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      tableNumber: data.tableNumber.present
          ? data.tableNumber.value
          : this.tableNumber,
      capacity: data.capacity.present ? data.capacity.value : this.capacity,
      seatedCount: data.seatedCount.present
          ? data.seatedCount.value
          : this.seatedCount,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTable(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('tableNumber: $tableNumber, ')
          ..write('capacity: $capacity, ')
          ..write('seatedCount: $seatedCount, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    eventId,
    tableNumber,
    capacity,
    seatedCount,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTable &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.tableNumber == this.tableNumber &&
          other.capacity == this.capacity &&
          other.seatedCount == this.seatedCount &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class TablesTableCompanion extends UpdateCompanion<LocalTable> {
  final Value<int> id;
  final Value<int> eventId;
  final Value<String> tableNumber;
  final Value<int> capacity;
  final Value<int> seatedCount;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const TablesTableCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.tableNumber = const Value.absent(),
    this.capacity = const Value.absent(),
    this.seatedCount = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TablesTableCompanion.insert({
    this.id = const Value.absent(),
    required int eventId,
    required String tableNumber,
    this.capacity = const Value.absent(),
    this.seatedCount = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : eventId = Value(eventId),
       tableNumber = Value(tableNumber);
  static Insertable<LocalTable> custom({
    Expression<int>? id,
    Expression<int>? eventId,
    Expression<String>? tableNumber,
    Expression<int>? capacity,
    Expression<int>? seatedCount,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (tableNumber != null) 'table_number': tableNumber,
      if (capacity != null) 'capacity': capacity,
      if (seatedCount != null) 'seated_count': seatedCount,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TablesTableCompanion copyWith({
    Value<int>? id,
    Value<int>? eventId,
    Value<String>? tableNumber,
    Value<int>? capacity,
    Value<int>? seatedCount,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return TablesTableCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      tableNumber: tableNumber ?? this.tableNumber,
      capacity: capacity ?? this.capacity,
      seatedCount: seatedCount ?? this.seatedCount,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (tableNumber.present) {
      map['table_number'] = Variable<String>(tableNumber.value);
    }
    if (capacity.present) {
      map['capacity'] = Variable<int>(capacity.value);
    }
    if (seatedCount.present) {
      map['seated_count'] = Variable<int>(seatedCount.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TablesTableCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('tableNumber: $tableNumber, ')
          ..write('capacity: $capacity, ')
          ..write('seatedCount: $seatedCount, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DirectoryGuestsTableTable extends DirectoryGuestsTable
    with TableInfo<$DirectoryGuestsTableTable, LocalDirectoryGuest> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DirectoryGuestsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _defaultCompanionsMeta = const VerificationMeta(
    'defaultCompanions',
  );
  @override
  late final GeneratedColumn<int> defaultCompanions = GeneratedColumn<int>(
    'default_companions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _doNotMessageMeta = const VerificationMeta(
    'doNotMessage',
  );
  @override
  late final GeneratedColumn<bool> doNotMessage = GeneratedColumn<bool>(
    'do_not_message',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("do_not_message" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _groupIdsMeta = const VerificationMeta(
    'groupIds',
  );
  @override
  late final GeneratedColumn<String> groupIds = GeneratedColumn<String>(
    'group_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    phone,
    defaultCompanions,
    notes,
    doNotMessage,
    isActive,
    groupIds,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'directory_guests';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalDirectoryGuest> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('default_companions')) {
      context.handle(
        _defaultCompanionsMeta,
        defaultCompanions.isAcceptableOrUnknown(
          data['default_companions']!,
          _defaultCompanionsMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('do_not_message')) {
      context.handle(
        _doNotMessageMeta,
        doNotMessage.isAcceptableOrUnknown(
          data['do_not_message']!,
          _doNotMessageMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('group_ids')) {
      context.handle(
        _groupIdsMeta,
        groupIds.isAcceptableOrUnknown(data['group_ids']!, _groupIdsMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalDirectoryGuest map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalDirectoryGuest(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      defaultCompanions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_companions'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      doNotMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}do_not_message'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      groupIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_ids'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $DirectoryGuestsTableTable createAlias(String alias) {
    return $DirectoryGuestsTableTable(attachedDatabase, alias);
  }
}

class LocalDirectoryGuest extends DataClass
    implements Insertable<LocalDirectoryGuest> {
  final int id;
  final String name;
  final String phone;
  final int defaultCompanions;
  final String notes;
  final bool doNotMessage;
  final bool isActive;
  final String groupIds;
  final int version;
  final DateTime? updatedAt;
  const LocalDirectoryGuest({
    required this.id,
    required this.name,
    required this.phone,
    required this.defaultCompanions,
    required this.notes,
    required this.doNotMessage,
    required this.isActive,
    required this.groupIds,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    map['default_companions'] = Variable<int>(defaultCompanions);
    map['notes'] = Variable<String>(notes);
    map['do_not_message'] = Variable<bool>(doNotMessage);
    map['is_active'] = Variable<bool>(isActive);
    map['group_ids'] = Variable<String>(groupIds);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  DirectoryGuestsTableCompanion toCompanion(bool nullToAbsent) {
    return DirectoryGuestsTableCompanion(
      id: Value(id),
      name: Value(name),
      phone: Value(phone),
      defaultCompanions: Value(defaultCompanions),
      notes: Value(notes),
      doNotMessage: Value(doNotMessage),
      isActive: Value(isActive),
      groupIds: Value(groupIds),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalDirectoryGuest.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalDirectoryGuest(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      defaultCompanions: serializer.fromJson<int>(json['defaultCompanions']),
      notes: serializer.fromJson<String>(json['notes']),
      doNotMessage: serializer.fromJson<bool>(json['doNotMessage']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      groupIds: serializer.fromJson<String>(json['groupIds']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'defaultCompanions': serializer.toJson<int>(defaultCompanions),
      'notes': serializer.toJson<String>(notes),
      'doNotMessage': serializer.toJson<bool>(doNotMessage),
      'isActive': serializer.toJson<bool>(isActive),
      'groupIds': serializer.toJson<String>(groupIds),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalDirectoryGuest copyWith({
    int? id,
    String? name,
    String? phone,
    int? defaultCompanions,
    String? notes,
    bool? doNotMessage,
    bool? isActive,
    String? groupIds,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalDirectoryGuest(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    defaultCompanions: defaultCompanions ?? this.defaultCompanions,
    notes: notes ?? this.notes,
    doNotMessage: doNotMessage ?? this.doNotMessage,
    isActive: isActive ?? this.isActive,
    groupIds: groupIds ?? this.groupIds,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalDirectoryGuest copyWithCompanion(DirectoryGuestsTableCompanion data) {
    return LocalDirectoryGuest(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      defaultCompanions: data.defaultCompanions.present
          ? data.defaultCompanions.value
          : this.defaultCompanions,
      notes: data.notes.present ? data.notes.value : this.notes,
      doNotMessage: data.doNotMessage.present
          ? data.doNotMessage.value
          : this.doNotMessage,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      groupIds: data.groupIds.present ? data.groupIds.value : this.groupIds,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalDirectoryGuest(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('defaultCompanions: $defaultCompanions, ')
          ..write('notes: $notes, ')
          ..write('doNotMessage: $doNotMessage, ')
          ..write('isActive: $isActive, ')
          ..write('groupIds: $groupIds, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    phone,
    defaultCompanions,
    notes,
    doNotMessage,
    isActive,
    groupIds,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalDirectoryGuest &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.defaultCompanions == this.defaultCompanions &&
          other.notes == this.notes &&
          other.doNotMessage == this.doNotMessage &&
          other.isActive == this.isActive &&
          other.groupIds == this.groupIds &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class DirectoryGuestsTableCompanion
    extends UpdateCompanion<LocalDirectoryGuest> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> phone;
  final Value<int> defaultCompanions;
  final Value<String> notes;
  final Value<bool> doNotMessage;
  final Value<bool> isActive;
  final Value<String> groupIds;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const DirectoryGuestsTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.defaultCompanions = const Value.absent(),
    this.notes = const Value.absent(),
    this.doNotMessage = const Value.absent(),
    this.isActive = const Value.absent(),
    this.groupIds = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DirectoryGuestsTableCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    this.defaultCompanions = const Value.absent(),
    this.notes = const Value.absent(),
    this.doNotMessage = const Value.absent(),
    this.isActive = const Value.absent(),
    this.groupIds = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<LocalDirectoryGuest> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<int>? defaultCompanions,
    Expression<String>? notes,
    Expression<bool>? doNotMessage,
    Expression<bool>? isActive,
    Expression<String>? groupIds,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (defaultCompanions != null) 'default_companions': defaultCompanions,
      if (notes != null) 'notes': notes,
      if (doNotMessage != null) 'do_not_message': doNotMessage,
      if (isActive != null) 'is_active': isActive,
      if (groupIds != null) 'group_ids': groupIds,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DirectoryGuestsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? phone,
    Value<int>? defaultCompanions,
    Value<String>? notes,
    Value<bool>? doNotMessage,
    Value<bool>? isActive,
    Value<String>? groupIds,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return DirectoryGuestsTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      defaultCompanions: defaultCompanions ?? this.defaultCompanions,
      notes: notes ?? this.notes,
      doNotMessage: doNotMessage ?? this.doNotMessage,
      isActive: isActive ?? this.isActive,
      groupIds: groupIds ?? this.groupIds,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (defaultCompanions.present) {
      map['default_companions'] = Variable<int>(defaultCompanions.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (doNotMessage.present) {
      map['do_not_message'] = Variable<bool>(doNotMessage.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (groupIds.present) {
      map['group_ids'] = Variable<String>(groupIds.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DirectoryGuestsTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('defaultCompanions: $defaultCompanions, ')
          ..write('notes: $notes, ')
          ..write('doNotMessage: $doNotMessage, ')
          ..write('isActive: $isActive, ')
          ..write('groupIds: $groupIds, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $GuestGroupsTableTable extends GuestGroupsTable
    with TableInfo<$GuestGroupsTableTable, LocalGuestGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GuestGroupsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('amber'),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _memberCountMeta = const VerificationMeta(
    'memberCount',
  );
  @override
  late final GeneratedColumn<int> memberCount = GeneratedColumn<int>(
    'member_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    color,
    description,
    memberCount,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'guest_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalGuestGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('member_count')) {
      context.handle(
        _memberCountMeta,
        memberCount.isAcceptableOrUnknown(
          data['member_count']!,
          _memberCountMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalGuestGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalGuestGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      memberCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}member_count'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $GuestGroupsTableTable createAlias(String alias) {
    return $GuestGroupsTableTable(attachedDatabase, alias);
  }
}

class LocalGuestGroup extends DataClass implements Insertable<LocalGuestGroup> {
  final int id;
  final String name;
  final String color;
  final String description;
  final int memberCount;
  final int version;
  final DateTime? updatedAt;
  const LocalGuestGroup({
    required this.id,
    required this.name,
    required this.color,
    required this.description,
    required this.memberCount,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<String>(color);
    map['description'] = Variable<String>(description);
    map['member_count'] = Variable<int>(memberCount);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  GuestGroupsTableCompanion toCompanion(bool nullToAbsent) {
    return GuestGroupsTableCompanion(
      id: Value(id),
      name: Value(name),
      color: Value(color),
      description: Value(description),
      memberCount: Value(memberCount),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalGuestGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalGuestGroup(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String>(json['color']),
      description: serializer.fromJson<String>(json['description']),
      memberCount: serializer.fromJson<int>(json['memberCount']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String>(color),
      'description': serializer.toJson<String>(description),
      'memberCount': serializer.toJson<int>(memberCount),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalGuestGroup copyWith({
    int? id,
    String? name,
    String? color,
    String? description,
    int? memberCount,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalGuestGroup(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    description: description ?? this.description,
    memberCount: memberCount ?? this.memberCount,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalGuestGroup copyWithCompanion(GuestGroupsTableCompanion data) {
    return LocalGuestGroup(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      description: data.description.present
          ? data.description.value
          : this.description,
      memberCount: data.memberCount.present
          ? data.memberCount.value
          : this.memberCount,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalGuestGroup(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('description: $description, ')
          ..write('memberCount: $memberCount, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    color,
    description,
    memberCount,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalGuestGroup &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.description == this.description &&
          other.memberCount == this.memberCount &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class GuestGroupsTableCompanion extends UpdateCompanion<LocalGuestGroup> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> color;
  final Value<String> description;
  final Value<int> memberCount;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const GuestGroupsTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.description = const Value.absent(),
    this.memberCount = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  GuestGroupsTableCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.color = const Value.absent(),
    this.description = const Value.absent(),
    this.memberCount = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<LocalGuestGroup> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<String>? description,
    Expression<int>? memberCount,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (description != null) 'description': description,
      if (memberCount != null) 'member_count': memberCount,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  GuestGroupsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? color,
    Value<String>? description,
    Value<int>? memberCount,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return GuestGroupsTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      description: description ?? this.description,
      memberCount: memberCount ?? this.memberCount,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (memberCount.present) {
      map['member_count'] = Variable<int>(memberCount.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GuestGroupsTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('description: $description, ')
          ..write('memberCount: $memberCount, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $GuestGroupMembershipsTableTable extends GuestGroupMembershipsTable
    with
        TableInfo<$GuestGroupMembershipsTableTable, LocalGuestGroupMembership> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GuestGroupMembershipsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _guestIdMeta = const VerificationMeta(
    'guestId',
  );
  @override
  late final GeneratedColumn<int> guestId = GeneratedColumn<int>(
    'guest_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<int> groupId = GeneratedColumn<int>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    guestId,
    groupId,
    addedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'guest_group_memberships';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalGuestGroupMembership> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('guest_id')) {
      context.handle(
        _guestIdMeta,
        guestId.isAcceptableOrUnknown(data['guest_id']!, _guestIdMeta),
      );
    } else if (isInserting) {
      context.missing(_guestIdMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalGuestGroupMembership map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalGuestGroupMembership(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      guestId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}guest_id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}group_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $GuestGroupMembershipsTableTable createAlias(String alias) {
    return $GuestGroupMembershipsTableTable(attachedDatabase, alias);
  }
}

class LocalGuestGroupMembership extends DataClass
    implements Insertable<LocalGuestGroupMembership> {
  final int id;
  final int guestId;
  final int groupId;
  final DateTime? addedAt;
  final int version;
  const LocalGuestGroupMembership({
    required this.id,
    required this.guestId,
    required this.groupId,
    this.addedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['guest_id'] = Variable<int>(guestId);
    map['group_id'] = Variable<int>(groupId);
    if (!nullToAbsent || addedAt != null) {
      map['added_at'] = Variable<DateTime>(addedAt);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  GuestGroupMembershipsTableCompanion toCompanion(bool nullToAbsent) {
    return GuestGroupMembershipsTableCompanion(
      id: Value(id),
      guestId: Value(guestId),
      groupId: Value(groupId),
      addedAt: addedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(addedAt),
      version: Value(version),
    );
  }

  factory LocalGuestGroupMembership.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalGuestGroupMembership(
      id: serializer.fromJson<int>(json['id']),
      guestId: serializer.fromJson<int>(json['guestId']),
      groupId: serializer.fromJson<int>(json['groupId']),
      addedAt: serializer.fromJson<DateTime?>(json['addedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'guestId': serializer.toJson<int>(guestId),
      'groupId': serializer.toJson<int>(groupId),
      'addedAt': serializer.toJson<DateTime?>(addedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  LocalGuestGroupMembership copyWith({
    int? id,
    int? guestId,
    int? groupId,
    Value<DateTime?> addedAt = const Value.absent(),
    int? version,
  }) => LocalGuestGroupMembership(
    id: id ?? this.id,
    guestId: guestId ?? this.guestId,
    groupId: groupId ?? this.groupId,
    addedAt: addedAt.present ? addedAt.value : this.addedAt,
    version: version ?? this.version,
  );
  LocalGuestGroupMembership copyWithCompanion(
    GuestGroupMembershipsTableCompanion data,
  ) {
    return LocalGuestGroupMembership(
      id: data.id.present ? data.id.value : this.id,
      guestId: data.guestId.present ? data.guestId.value : this.guestId,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalGuestGroupMembership(')
          ..write('id: $id, ')
          ..write('guestId: $guestId, ')
          ..write('groupId: $groupId, ')
          ..write('addedAt: $addedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, guestId, groupId, addedAt, version);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalGuestGroupMembership &&
          other.id == this.id &&
          other.guestId == this.guestId &&
          other.groupId == this.groupId &&
          other.addedAt == this.addedAt &&
          other.version == this.version);
}

class GuestGroupMembershipsTableCompanion
    extends UpdateCompanion<LocalGuestGroupMembership> {
  final Value<int> id;
  final Value<int> guestId;
  final Value<int> groupId;
  final Value<DateTime?> addedAt;
  final Value<int> version;
  const GuestGroupMembershipsTableCompanion({
    this.id = const Value.absent(),
    this.guestId = const Value.absent(),
    this.groupId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.version = const Value.absent(),
  });
  GuestGroupMembershipsTableCompanion.insert({
    this.id = const Value.absent(),
    required int guestId,
    required int groupId,
    this.addedAt = const Value.absent(),
    this.version = const Value.absent(),
  }) : guestId = Value(guestId),
       groupId = Value(groupId);
  static Insertable<LocalGuestGroupMembership> custom({
    Expression<int>? id,
    Expression<int>? guestId,
    Expression<int>? groupId,
    Expression<DateTime>? addedAt,
    Expression<int>? version,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (guestId != null) 'guest_id': guestId,
      if (groupId != null) 'group_id': groupId,
      if (addedAt != null) 'added_at': addedAt,
      if (version != null) 'version': version,
    });
  }

  GuestGroupMembershipsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? guestId,
    Value<int>? groupId,
    Value<DateTime?>? addedAt,
    Value<int>? version,
  }) {
    return GuestGroupMembershipsTableCompanion(
      id: id ?? this.id,
      guestId: guestId ?? this.guestId,
      groupId: groupId ?? this.groupId,
      addedAt: addedAt ?? this.addedAt,
      version: version ?? this.version,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (guestId.present) {
      map['guest_id'] = Variable<int>(guestId.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<int>(groupId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GuestGroupMembershipsTableCompanion(')
          ..write('id: $id, ')
          ..write('guestId: $guestId, ')
          ..write('groupId: $groupId, ')
          ..write('addedAt: $addedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }
}

class $EventGuestsTableTable extends EventGuestsTable
    with TableInfo<$EventGuestsTableTable, LocalEventGuest> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventGuestsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guestIdMeta = const VerificationMeta(
    'guestId',
  );
  @override
  late final GeneratedColumn<int> guestId = GeneratedColumn<int>(
    'guest_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _snapshotNameMeta = const VerificationMeta(
    'snapshotName',
  );
  @override
  late final GeneratedColumn<String> snapshotName = GeneratedColumn<String>(
    'snapshot_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotPhoneMeta = const VerificationMeta(
    'snapshotPhone',
  );
  @override
  late final GeneratedColumn<String> snapshotPhone = GeneratedColumn<String>(
    'snapshot_phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _allowedCompanionsMeta = const VerificationMeta(
    'allowedCompanions',
  );
  @override
  late final GeneratedColumn<int> allowedCompanions = GeneratedColumn<int>(
    'allowed_companions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _confirmedCompanionsMeta =
      const VerificationMeta('confirmedCompanions');
  @override
  late final GeneratedColumn<int> confirmedCompanions = GeneratedColumn<int>(
    'confirmed_companions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _qrTokenMeta = const VerificationMeta(
    'qrToken',
  );
  @override
  late final GeneratedColumn<String> qrToken = GeneratedColumn<String>(
    'qr_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rsvpTokenMeta = const VerificationMeta(
    'rsvpToken',
  );
  @override
  late final GeneratedColumn<String> rsvpToken = GeneratedColumn<String>(
    'rsvp_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _rsvpStatusMeta = const VerificationMeta(
    'rsvpStatus',
  );
  @override
  late final GeneratedColumn<String> rsvpStatus = GeneratedColumn<String>(
    'rsvp_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _rsvpSentAtMeta = const VerificationMeta(
    'rsvpSentAt',
  );
  @override
  late final GeneratedColumn<DateTime> rsvpSentAt = GeneratedColumn<DateTime>(
    'rsvp_sent_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rsvpRespondedAtMeta = const VerificationMeta(
    'rsvpRespondedAt',
  );
  @override
  late final GeneratedColumn<DateTime> rsvpRespondedAt =
      GeneratedColumn<DateTime>(
        'rsvp_responded_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _whatsappStatusMeta = const VerificationMeta(
    'whatsappStatus',
  );
  @override
  late final GeneratedColumn<String> whatsappStatus = GeneratedColumn<String>(
    'whatsapp_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('not_sent'),
  );
  static const VerificationMeta _whatsappErrorMeta = const VerificationMeta(
    'whatsappError',
  );
  @override
  late final GeneratedColumn<String> whatsappError = GeneratedColumn<String>(
    'whatsapp_error',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _whatsappSentAtMeta = const VerificationMeta(
    'whatsappSentAt',
  );
  @override
  late final GeneratedColumn<DateTime> whatsappSentAt =
      GeneratedColumn<DateTime>(
        'whatsapp_sent_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _whatsappDeliveredAtMeta =
      const VerificationMeta('whatsappDeliveredAt');
  @override
  late final GeneratedColumn<DateTime> whatsappDeliveredAt =
      GeneratedColumn<DateTime>(
        'whatsapp_delivered_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _whatsappReadAtMeta = const VerificationMeta(
    'whatsappReadAt',
  );
  @override
  late final GeneratedColumn<DateTime> whatsappReadAt =
      GeneratedColumn<DateTime>(
        'whatsapp_read_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _whatsappFailedAtMeta = const VerificationMeta(
    'whatsappFailedAt',
  );
  @override
  late final GeneratedColumn<DateTime> whatsappFailedAt =
      GeneratedColumn<DateTime>(
        'whatsapp_failed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _rsvpSourceMeta = const VerificationMeta(
    'rsvpSource',
  );
  @override
  late final GeneratedColumn<String> rsvpSource = GeneratedColumn<String>(
    'rsvp_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _doNotMessageMeta = const VerificationMeta(
    'doNotMessage',
  );
  @override
  late final GeneratedColumn<bool> doNotMessage = GeneratedColumn<bool>(
    'do_not_message',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("do_not_message" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tableIdMeta = const VerificationMeta(
    'tableId',
  );
  @override
  late final GeneratedColumn<int> tableId = GeneratedColumn<int>(
    'table_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tableNumberMeta = const VerificationMeta(
    'tableNumber',
  );
  @override
  late final GeneratedColumn<String> tableNumber = GeneratedColumn<String>(
    'table_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCheckedInMeta = const VerificationMeta(
    'isCheckedIn',
  );
  @override
  late final GeneratedColumn<bool> isCheckedIn = GeneratedColumn<bool>(
    'is_checked_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_checked_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    guestId,
    name,
    phone,
    snapshotName,
    snapshotPhone,
    allowedCompanions,
    confirmedCompanions,
    qrToken,
    rsvpToken,
    rsvpStatus,
    rsvpSentAt,
    rsvpRespondedAt,
    whatsappStatus,
    whatsappError,
    whatsappSentAt,
    whatsappDeliveredAt,
    whatsappReadAt,
    whatsappFailedAt,
    rsvpSource,
    doNotMessage,
    tableId,
    tableNumber,
    isCheckedIn,
    source,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'event_guests';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEventGuest> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('guest_id')) {
      context.handle(
        _guestIdMeta,
        guestId.isAcceptableOrUnknown(data['guest_id']!, _guestIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('snapshot_name')) {
      context.handle(
        _snapshotNameMeta,
        snapshotName.isAcceptableOrUnknown(
          data['snapshot_name']!,
          _snapshotNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_snapshotNameMeta);
    }
    if (data.containsKey('snapshot_phone')) {
      context.handle(
        _snapshotPhoneMeta,
        snapshotPhone.isAcceptableOrUnknown(
          data['snapshot_phone']!,
          _snapshotPhoneMeta,
        ),
      );
    }
    if (data.containsKey('allowed_companions')) {
      context.handle(
        _allowedCompanionsMeta,
        allowedCompanions.isAcceptableOrUnknown(
          data['allowed_companions']!,
          _allowedCompanionsMeta,
        ),
      );
    }
    if (data.containsKey('confirmed_companions')) {
      context.handle(
        _confirmedCompanionsMeta,
        confirmedCompanions.isAcceptableOrUnknown(
          data['confirmed_companions']!,
          _confirmedCompanionsMeta,
        ),
      );
    }
    if (data.containsKey('qr_token')) {
      context.handle(
        _qrTokenMeta,
        qrToken.isAcceptableOrUnknown(data['qr_token']!, _qrTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_qrTokenMeta);
    }
    if (data.containsKey('rsvp_token')) {
      context.handle(
        _rsvpTokenMeta,
        rsvpToken.isAcceptableOrUnknown(data['rsvp_token']!, _rsvpTokenMeta),
      );
    }
    if (data.containsKey('rsvp_status')) {
      context.handle(
        _rsvpStatusMeta,
        rsvpStatus.isAcceptableOrUnknown(data['rsvp_status']!, _rsvpStatusMeta),
      );
    }
    if (data.containsKey('rsvp_sent_at')) {
      context.handle(
        _rsvpSentAtMeta,
        rsvpSentAt.isAcceptableOrUnknown(
          data['rsvp_sent_at']!,
          _rsvpSentAtMeta,
        ),
      );
    }
    if (data.containsKey('rsvp_responded_at')) {
      context.handle(
        _rsvpRespondedAtMeta,
        rsvpRespondedAt.isAcceptableOrUnknown(
          data['rsvp_responded_at']!,
          _rsvpRespondedAtMeta,
        ),
      );
    }
    if (data.containsKey('whatsapp_status')) {
      context.handle(
        _whatsappStatusMeta,
        whatsappStatus.isAcceptableOrUnknown(
          data['whatsapp_status']!,
          _whatsappStatusMeta,
        ),
      );
    }
    if (data.containsKey('whatsapp_error')) {
      context.handle(
        _whatsappErrorMeta,
        whatsappError.isAcceptableOrUnknown(
          data['whatsapp_error']!,
          _whatsappErrorMeta,
        ),
      );
    }
    if (data.containsKey('whatsapp_sent_at')) {
      context.handle(
        _whatsappSentAtMeta,
        whatsappSentAt.isAcceptableOrUnknown(
          data['whatsapp_sent_at']!,
          _whatsappSentAtMeta,
        ),
      );
    }
    if (data.containsKey('whatsapp_delivered_at')) {
      context.handle(
        _whatsappDeliveredAtMeta,
        whatsappDeliveredAt.isAcceptableOrUnknown(
          data['whatsapp_delivered_at']!,
          _whatsappDeliveredAtMeta,
        ),
      );
    }
    if (data.containsKey('whatsapp_read_at')) {
      context.handle(
        _whatsappReadAtMeta,
        whatsappReadAt.isAcceptableOrUnknown(
          data['whatsapp_read_at']!,
          _whatsappReadAtMeta,
        ),
      );
    }
    if (data.containsKey('whatsapp_failed_at')) {
      context.handle(
        _whatsappFailedAtMeta,
        whatsappFailedAt.isAcceptableOrUnknown(
          data['whatsapp_failed_at']!,
          _whatsappFailedAtMeta,
        ),
      );
    }
    if (data.containsKey('rsvp_source')) {
      context.handle(
        _rsvpSourceMeta,
        rsvpSource.isAcceptableOrUnknown(data['rsvp_source']!, _rsvpSourceMeta),
      );
    }
    if (data.containsKey('do_not_message')) {
      context.handle(
        _doNotMessageMeta,
        doNotMessage.isAcceptableOrUnknown(
          data['do_not_message']!,
          _doNotMessageMeta,
        ),
      );
    }
    if (data.containsKey('table_id')) {
      context.handle(
        _tableIdMeta,
        tableId.isAcceptableOrUnknown(data['table_id']!, _tableIdMeta),
      );
    }
    if (data.containsKey('table_number')) {
      context.handle(
        _tableNumberMeta,
        tableNumber.isAcceptableOrUnknown(
          data['table_number']!,
          _tableNumberMeta,
        ),
      );
    }
    if (data.containsKey('is_checked_in')) {
      context.handle(
        _isCheckedInMeta,
        isCheckedIn.isAcceptableOrUnknown(
          data['is_checked_in']!,
          _isCheckedInMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {qrToken},
  ];
  @override
  LocalEventGuest map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEventGuest(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      guestId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}guest_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      snapshotName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_name'],
      )!,
      snapshotPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_phone'],
      )!,
      allowedCompanions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}allowed_companions'],
      )!,
      confirmedCompanions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confirmed_companions'],
      )!,
      qrToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}qr_token'],
      )!,
      rsvpToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rsvp_token'],
      )!,
      rsvpStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rsvp_status'],
      )!,
      rsvpSentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}rsvp_sent_at'],
      ),
      rsvpRespondedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}rsvp_responded_at'],
      ),
      whatsappStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}whatsapp_status'],
      )!,
      whatsappError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}whatsapp_error'],
      )!,
      whatsappSentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}whatsapp_sent_at'],
      ),
      whatsappDeliveredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}whatsapp_delivered_at'],
      ),
      whatsappReadAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}whatsapp_read_at'],
      ),
      whatsappFailedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}whatsapp_failed_at'],
      ),
      rsvpSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rsvp_source'],
      )!,
      doNotMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}do_not_message'],
      )!,
      tableId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}table_id'],
      ),
      tableNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}table_number'],
      ),
      isCheckedIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_checked_in'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $EventGuestsTableTable createAlias(String alias) {
    return $EventGuestsTableTable(attachedDatabase, alias);
  }
}

class LocalEventGuest extends DataClass implements Insertable<LocalEventGuest> {
  final int id;
  final int eventId;
  final int? guestId;
  final String name;
  final String phone;
  final String snapshotName;
  final String snapshotPhone;
  final int allowedCompanions;
  final int confirmedCompanions;
  final String qrToken;
  final String rsvpToken;
  final String rsvpStatus;
  final DateTime? rsvpSentAt;
  final DateTime? rsvpRespondedAt;
  final String whatsappStatus;
  final String whatsappError;
  final DateTime? whatsappSentAt;
  final DateTime? whatsappDeliveredAt;
  final DateTime? whatsappReadAt;
  final DateTime? whatsappFailedAt;
  final String rsvpSource;
  final bool doNotMessage;
  final int? tableId;
  final String? tableNumber;
  final bool isCheckedIn;
  final String source;
  final int version;
  final DateTime? updatedAt;
  const LocalEventGuest({
    required this.id,
    required this.eventId,
    this.guestId,
    required this.name,
    required this.phone,
    required this.snapshotName,
    required this.snapshotPhone,
    required this.allowedCompanions,
    required this.confirmedCompanions,
    required this.qrToken,
    required this.rsvpToken,
    required this.rsvpStatus,
    this.rsvpSentAt,
    this.rsvpRespondedAt,
    required this.whatsappStatus,
    required this.whatsappError,
    this.whatsappSentAt,
    this.whatsappDeliveredAt,
    this.whatsappReadAt,
    this.whatsappFailedAt,
    required this.rsvpSource,
    required this.doNotMessage,
    this.tableId,
    this.tableNumber,
    required this.isCheckedIn,
    required this.source,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<int>(eventId);
    if (!nullToAbsent || guestId != null) {
      map['guest_id'] = Variable<int>(guestId);
    }
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    map['snapshot_name'] = Variable<String>(snapshotName);
    map['snapshot_phone'] = Variable<String>(snapshotPhone);
    map['allowed_companions'] = Variable<int>(allowedCompanions);
    map['confirmed_companions'] = Variable<int>(confirmedCompanions);
    map['qr_token'] = Variable<String>(qrToken);
    map['rsvp_token'] = Variable<String>(rsvpToken);
    map['rsvp_status'] = Variable<String>(rsvpStatus);
    if (!nullToAbsent || rsvpSentAt != null) {
      map['rsvp_sent_at'] = Variable<DateTime>(rsvpSentAt);
    }
    if (!nullToAbsent || rsvpRespondedAt != null) {
      map['rsvp_responded_at'] = Variable<DateTime>(rsvpRespondedAt);
    }
    map['whatsapp_status'] = Variable<String>(whatsappStatus);
    map['whatsapp_error'] = Variable<String>(whatsappError);
    if (!nullToAbsent || whatsappSentAt != null) {
      map['whatsapp_sent_at'] = Variable<DateTime>(whatsappSentAt);
    }
    if (!nullToAbsent || whatsappDeliveredAt != null) {
      map['whatsapp_delivered_at'] = Variable<DateTime>(whatsappDeliveredAt);
    }
    if (!nullToAbsent || whatsappReadAt != null) {
      map['whatsapp_read_at'] = Variable<DateTime>(whatsappReadAt);
    }
    if (!nullToAbsent || whatsappFailedAt != null) {
      map['whatsapp_failed_at'] = Variable<DateTime>(whatsappFailedAt);
    }
    map['rsvp_source'] = Variable<String>(rsvpSource);
    map['do_not_message'] = Variable<bool>(doNotMessage);
    if (!nullToAbsent || tableId != null) {
      map['table_id'] = Variable<int>(tableId);
    }
    if (!nullToAbsent || tableNumber != null) {
      map['table_number'] = Variable<String>(tableNumber);
    }
    map['is_checked_in'] = Variable<bool>(isCheckedIn);
    map['source'] = Variable<String>(source);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  EventGuestsTableCompanion toCompanion(bool nullToAbsent) {
    return EventGuestsTableCompanion(
      id: Value(id),
      eventId: Value(eventId),
      guestId: guestId == null && nullToAbsent
          ? const Value.absent()
          : Value(guestId),
      name: Value(name),
      phone: Value(phone),
      snapshotName: Value(snapshotName),
      snapshotPhone: Value(snapshotPhone),
      allowedCompanions: Value(allowedCompanions),
      confirmedCompanions: Value(confirmedCompanions),
      qrToken: Value(qrToken),
      rsvpToken: Value(rsvpToken),
      rsvpStatus: Value(rsvpStatus),
      rsvpSentAt: rsvpSentAt == null && nullToAbsent
          ? const Value.absent()
          : Value(rsvpSentAt),
      rsvpRespondedAt: rsvpRespondedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(rsvpRespondedAt),
      whatsappStatus: Value(whatsappStatus),
      whatsappError: Value(whatsappError),
      whatsappSentAt: whatsappSentAt == null && nullToAbsent
          ? const Value.absent()
          : Value(whatsappSentAt),
      whatsappDeliveredAt: whatsappDeliveredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(whatsappDeliveredAt),
      whatsappReadAt: whatsappReadAt == null && nullToAbsent
          ? const Value.absent()
          : Value(whatsappReadAt),
      whatsappFailedAt: whatsappFailedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(whatsappFailedAt),
      rsvpSource: Value(rsvpSource),
      doNotMessage: Value(doNotMessage),
      tableId: tableId == null && nullToAbsent
          ? const Value.absent()
          : Value(tableId),
      tableNumber: tableNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(tableNumber),
      isCheckedIn: Value(isCheckedIn),
      source: Value(source),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalEventGuest.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEventGuest(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<int>(json['eventId']),
      guestId: serializer.fromJson<int?>(json['guestId']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      snapshotName: serializer.fromJson<String>(json['snapshotName']),
      snapshotPhone: serializer.fromJson<String>(json['snapshotPhone']),
      allowedCompanions: serializer.fromJson<int>(json['allowedCompanions']),
      confirmedCompanions: serializer.fromJson<int>(
        json['confirmedCompanions'],
      ),
      qrToken: serializer.fromJson<String>(json['qrToken']),
      rsvpToken: serializer.fromJson<String>(json['rsvpToken']),
      rsvpStatus: serializer.fromJson<String>(json['rsvpStatus']),
      rsvpSentAt: serializer.fromJson<DateTime?>(json['rsvpSentAt']),
      rsvpRespondedAt: serializer.fromJson<DateTime?>(json['rsvpRespondedAt']),
      whatsappStatus: serializer.fromJson<String>(json['whatsappStatus']),
      whatsappError: serializer.fromJson<String>(json['whatsappError']),
      whatsappSentAt: serializer.fromJson<DateTime?>(json['whatsappSentAt']),
      whatsappDeliveredAt: serializer.fromJson<DateTime?>(
        json['whatsappDeliveredAt'],
      ),
      whatsappReadAt: serializer.fromJson<DateTime?>(json['whatsappReadAt']),
      whatsappFailedAt: serializer.fromJson<DateTime?>(
        json['whatsappFailedAt'],
      ),
      rsvpSource: serializer.fromJson<String>(json['rsvpSource']),
      doNotMessage: serializer.fromJson<bool>(json['doNotMessage']),
      tableId: serializer.fromJson<int?>(json['tableId']),
      tableNumber: serializer.fromJson<String?>(json['tableNumber']),
      isCheckedIn: serializer.fromJson<bool>(json['isCheckedIn']),
      source: serializer.fromJson<String>(json['source']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<int>(eventId),
      'guestId': serializer.toJson<int?>(guestId),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'snapshotName': serializer.toJson<String>(snapshotName),
      'snapshotPhone': serializer.toJson<String>(snapshotPhone),
      'allowedCompanions': serializer.toJson<int>(allowedCompanions),
      'confirmedCompanions': serializer.toJson<int>(confirmedCompanions),
      'qrToken': serializer.toJson<String>(qrToken),
      'rsvpToken': serializer.toJson<String>(rsvpToken),
      'rsvpStatus': serializer.toJson<String>(rsvpStatus),
      'rsvpSentAt': serializer.toJson<DateTime?>(rsvpSentAt),
      'rsvpRespondedAt': serializer.toJson<DateTime?>(rsvpRespondedAt),
      'whatsappStatus': serializer.toJson<String>(whatsappStatus),
      'whatsappError': serializer.toJson<String>(whatsappError),
      'whatsappSentAt': serializer.toJson<DateTime?>(whatsappSentAt),
      'whatsappDeliveredAt': serializer.toJson<DateTime?>(whatsappDeliveredAt),
      'whatsappReadAt': serializer.toJson<DateTime?>(whatsappReadAt),
      'whatsappFailedAt': serializer.toJson<DateTime?>(whatsappFailedAt),
      'rsvpSource': serializer.toJson<String>(rsvpSource),
      'doNotMessage': serializer.toJson<bool>(doNotMessage),
      'tableId': serializer.toJson<int?>(tableId),
      'tableNumber': serializer.toJson<String?>(tableNumber),
      'isCheckedIn': serializer.toJson<bool>(isCheckedIn),
      'source': serializer.toJson<String>(source),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalEventGuest copyWith({
    int? id,
    int? eventId,
    Value<int?> guestId = const Value.absent(),
    String? name,
    String? phone,
    String? snapshotName,
    String? snapshotPhone,
    int? allowedCompanions,
    int? confirmedCompanions,
    String? qrToken,
    String? rsvpToken,
    String? rsvpStatus,
    Value<DateTime?> rsvpSentAt = const Value.absent(),
    Value<DateTime?> rsvpRespondedAt = const Value.absent(),
    String? whatsappStatus,
    String? whatsappError,
    Value<DateTime?> whatsappSentAt = const Value.absent(),
    Value<DateTime?> whatsappDeliveredAt = const Value.absent(),
    Value<DateTime?> whatsappReadAt = const Value.absent(),
    Value<DateTime?> whatsappFailedAt = const Value.absent(),
    String? rsvpSource,
    bool? doNotMessage,
    Value<int?> tableId = const Value.absent(),
    Value<String?> tableNumber = const Value.absent(),
    bool? isCheckedIn,
    String? source,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalEventGuest(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    guestId: guestId.present ? guestId.value : this.guestId,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    snapshotName: snapshotName ?? this.snapshotName,
    snapshotPhone: snapshotPhone ?? this.snapshotPhone,
    allowedCompanions: allowedCompanions ?? this.allowedCompanions,
    confirmedCompanions: confirmedCompanions ?? this.confirmedCompanions,
    qrToken: qrToken ?? this.qrToken,
    rsvpToken: rsvpToken ?? this.rsvpToken,
    rsvpStatus: rsvpStatus ?? this.rsvpStatus,
    rsvpSentAt: rsvpSentAt.present ? rsvpSentAt.value : this.rsvpSentAt,
    rsvpRespondedAt: rsvpRespondedAt.present
        ? rsvpRespondedAt.value
        : this.rsvpRespondedAt,
    whatsappStatus: whatsappStatus ?? this.whatsappStatus,
    whatsappError: whatsappError ?? this.whatsappError,
    whatsappSentAt: whatsappSentAt.present
        ? whatsappSentAt.value
        : this.whatsappSentAt,
    whatsappDeliveredAt: whatsappDeliveredAt.present
        ? whatsappDeliveredAt.value
        : this.whatsappDeliveredAt,
    whatsappReadAt: whatsappReadAt.present
        ? whatsappReadAt.value
        : this.whatsappReadAt,
    whatsappFailedAt: whatsappFailedAt.present
        ? whatsappFailedAt.value
        : this.whatsappFailedAt,
    rsvpSource: rsvpSource ?? this.rsvpSource,
    doNotMessage: doNotMessage ?? this.doNotMessage,
    tableId: tableId.present ? tableId.value : this.tableId,
    tableNumber: tableNumber.present ? tableNumber.value : this.tableNumber,
    isCheckedIn: isCheckedIn ?? this.isCheckedIn,
    source: source ?? this.source,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalEventGuest copyWithCompanion(EventGuestsTableCompanion data) {
    return LocalEventGuest(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      guestId: data.guestId.present ? data.guestId.value : this.guestId,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      snapshotName: data.snapshotName.present
          ? data.snapshotName.value
          : this.snapshotName,
      snapshotPhone: data.snapshotPhone.present
          ? data.snapshotPhone.value
          : this.snapshotPhone,
      allowedCompanions: data.allowedCompanions.present
          ? data.allowedCompanions.value
          : this.allowedCompanions,
      confirmedCompanions: data.confirmedCompanions.present
          ? data.confirmedCompanions.value
          : this.confirmedCompanions,
      qrToken: data.qrToken.present ? data.qrToken.value : this.qrToken,
      rsvpToken: data.rsvpToken.present ? data.rsvpToken.value : this.rsvpToken,
      rsvpStatus: data.rsvpStatus.present
          ? data.rsvpStatus.value
          : this.rsvpStatus,
      rsvpSentAt: data.rsvpSentAt.present
          ? data.rsvpSentAt.value
          : this.rsvpSentAt,
      rsvpRespondedAt: data.rsvpRespondedAt.present
          ? data.rsvpRespondedAt.value
          : this.rsvpRespondedAt,
      whatsappStatus: data.whatsappStatus.present
          ? data.whatsappStatus.value
          : this.whatsappStatus,
      whatsappError: data.whatsappError.present
          ? data.whatsappError.value
          : this.whatsappError,
      whatsappSentAt: data.whatsappSentAt.present
          ? data.whatsappSentAt.value
          : this.whatsappSentAt,
      whatsappDeliveredAt: data.whatsappDeliveredAt.present
          ? data.whatsappDeliveredAt.value
          : this.whatsappDeliveredAt,
      whatsappReadAt: data.whatsappReadAt.present
          ? data.whatsappReadAt.value
          : this.whatsappReadAt,
      whatsappFailedAt: data.whatsappFailedAt.present
          ? data.whatsappFailedAt.value
          : this.whatsappFailedAt,
      rsvpSource: data.rsvpSource.present
          ? data.rsvpSource.value
          : this.rsvpSource,
      doNotMessage: data.doNotMessage.present
          ? data.doNotMessage.value
          : this.doNotMessage,
      tableId: data.tableId.present ? data.tableId.value : this.tableId,
      tableNumber: data.tableNumber.present
          ? data.tableNumber.value
          : this.tableNumber,
      isCheckedIn: data.isCheckedIn.present
          ? data.isCheckedIn.value
          : this.isCheckedIn,
      source: data.source.present ? data.source.value : this.source,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEventGuest(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('guestId: $guestId, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('snapshotName: $snapshotName, ')
          ..write('snapshotPhone: $snapshotPhone, ')
          ..write('allowedCompanions: $allowedCompanions, ')
          ..write('confirmedCompanions: $confirmedCompanions, ')
          ..write('qrToken: $qrToken, ')
          ..write('rsvpToken: $rsvpToken, ')
          ..write('rsvpStatus: $rsvpStatus, ')
          ..write('rsvpSentAt: $rsvpSentAt, ')
          ..write('rsvpRespondedAt: $rsvpRespondedAt, ')
          ..write('whatsappStatus: $whatsappStatus, ')
          ..write('whatsappError: $whatsappError, ')
          ..write('whatsappSentAt: $whatsappSentAt, ')
          ..write('whatsappDeliveredAt: $whatsappDeliveredAt, ')
          ..write('whatsappReadAt: $whatsappReadAt, ')
          ..write('whatsappFailedAt: $whatsappFailedAt, ')
          ..write('rsvpSource: $rsvpSource, ')
          ..write('doNotMessage: $doNotMessage, ')
          ..write('tableId: $tableId, ')
          ..write('tableNumber: $tableNumber, ')
          ..write('isCheckedIn: $isCheckedIn, ')
          ..write('source: $source, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    eventId,
    guestId,
    name,
    phone,
    snapshotName,
    snapshotPhone,
    allowedCompanions,
    confirmedCompanions,
    qrToken,
    rsvpToken,
    rsvpStatus,
    rsvpSentAt,
    rsvpRespondedAt,
    whatsappStatus,
    whatsappError,
    whatsappSentAt,
    whatsappDeliveredAt,
    whatsappReadAt,
    whatsappFailedAt,
    rsvpSource,
    doNotMessage,
    tableId,
    tableNumber,
    isCheckedIn,
    source,
    version,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEventGuest &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.guestId == this.guestId &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.snapshotName == this.snapshotName &&
          other.snapshotPhone == this.snapshotPhone &&
          other.allowedCompanions == this.allowedCompanions &&
          other.confirmedCompanions == this.confirmedCompanions &&
          other.qrToken == this.qrToken &&
          other.rsvpToken == this.rsvpToken &&
          other.rsvpStatus == this.rsvpStatus &&
          other.rsvpSentAt == this.rsvpSentAt &&
          other.rsvpRespondedAt == this.rsvpRespondedAt &&
          other.whatsappStatus == this.whatsappStatus &&
          other.whatsappError == this.whatsappError &&
          other.whatsappSentAt == this.whatsappSentAt &&
          other.whatsappDeliveredAt == this.whatsappDeliveredAt &&
          other.whatsappReadAt == this.whatsappReadAt &&
          other.whatsappFailedAt == this.whatsappFailedAt &&
          other.rsvpSource == this.rsvpSource &&
          other.doNotMessage == this.doNotMessage &&
          other.tableId == this.tableId &&
          other.tableNumber == this.tableNumber &&
          other.isCheckedIn == this.isCheckedIn &&
          other.source == this.source &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class EventGuestsTableCompanion extends UpdateCompanion<LocalEventGuest> {
  final Value<int> id;
  final Value<int> eventId;
  final Value<int?> guestId;
  final Value<String> name;
  final Value<String> phone;
  final Value<String> snapshotName;
  final Value<String> snapshotPhone;
  final Value<int> allowedCompanions;
  final Value<int> confirmedCompanions;
  final Value<String> qrToken;
  final Value<String> rsvpToken;
  final Value<String> rsvpStatus;
  final Value<DateTime?> rsvpSentAt;
  final Value<DateTime?> rsvpRespondedAt;
  final Value<String> whatsappStatus;
  final Value<String> whatsappError;
  final Value<DateTime?> whatsappSentAt;
  final Value<DateTime?> whatsappDeliveredAt;
  final Value<DateTime?> whatsappReadAt;
  final Value<DateTime?> whatsappFailedAt;
  final Value<String> rsvpSource;
  final Value<bool> doNotMessage;
  final Value<int?> tableId;
  final Value<String?> tableNumber;
  final Value<bool> isCheckedIn;
  final Value<String> source;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const EventGuestsTableCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.guestId = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.snapshotName = const Value.absent(),
    this.snapshotPhone = const Value.absent(),
    this.allowedCompanions = const Value.absent(),
    this.confirmedCompanions = const Value.absent(),
    this.qrToken = const Value.absent(),
    this.rsvpToken = const Value.absent(),
    this.rsvpStatus = const Value.absent(),
    this.rsvpSentAt = const Value.absent(),
    this.rsvpRespondedAt = const Value.absent(),
    this.whatsappStatus = const Value.absent(),
    this.whatsappError = const Value.absent(),
    this.whatsappSentAt = const Value.absent(),
    this.whatsappDeliveredAt = const Value.absent(),
    this.whatsappReadAt = const Value.absent(),
    this.whatsappFailedAt = const Value.absent(),
    this.rsvpSource = const Value.absent(),
    this.doNotMessage = const Value.absent(),
    this.tableId = const Value.absent(),
    this.tableNumber = const Value.absent(),
    this.isCheckedIn = const Value.absent(),
    this.source = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EventGuestsTableCompanion.insert({
    this.id = const Value.absent(),
    required int eventId,
    this.guestId = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    required String snapshotName,
    this.snapshotPhone = const Value.absent(),
    this.allowedCompanions = const Value.absent(),
    this.confirmedCompanions = const Value.absent(),
    required String qrToken,
    this.rsvpToken = const Value.absent(),
    this.rsvpStatus = const Value.absent(),
    this.rsvpSentAt = const Value.absent(),
    this.rsvpRespondedAt = const Value.absent(),
    this.whatsappStatus = const Value.absent(),
    this.whatsappError = const Value.absent(),
    this.whatsappSentAt = const Value.absent(),
    this.whatsappDeliveredAt = const Value.absent(),
    this.whatsappReadAt = const Value.absent(),
    this.whatsappFailedAt = const Value.absent(),
    this.rsvpSource = const Value.absent(),
    this.doNotMessage = const Value.absent(),
    this.tableId = const Value.absent(),
    this.tableNumber = const Value.absent(),
    this.isCheckedIn = const Value.absent(),
    this.source = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : eventId = Value(eventId),
       name = Value(name),
       snapshotName = Value(snapshotName),
       qrToken = Value(qrToken);
  static Insertable<LocalEventGuest> custom({
    Expression<int>? id,
    Expression<int>? eventId,
    Expression<int>? guestId,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? snapshotName,
    Expression<String>? snapshotPhone,
    Expression<int>? allowedCompanions,
    Expression<int>? confirmedCompanions,
    Expression<String>? qrToken,
    Expression<String>? rsvpToken,
    Expression<String>? rsvpStatus,
    Expression<DateTime>? rsvpSentAt,
    Expression<DateTime>? rsvpRespondedAt,
    Expression<String>? whatsappStatus,
    Expression<String>? whatsappError,
    Expression<DateTime>? whatsappSentAt,
    Expression<DateTime>? whatsappDeliveredAt,
    Expression<DateTime>? whatsappReadAt,
    Expression<DateTime>? whatsappFailedAt,
    Expression<String>? rsvpSource,
    Expression<bool>? doNotMessage,
    Expression<int>? tableId,
    Expression<String>? tableNumber,
    Expression<bool>? isCheckedIn,
    Expression<String>? source,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (guestId != null) 'guest_id': guestId,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (snapshotName != null) 'snapshot_name': snapshotName,
      if (snapshotPhone != null) 'snapshot_phone': snapshotPhone,
      if (allowedCompanions != null) 'allowed_companions': allowedCompanions,
      if (confirmedCompanions != null)
        'confirmed_companions': confirmedCompanions,
      if (qrToken != null) 'qr_token': qrToken,
      if (rsvpToken != null) 'rsvp_token': rsvpToken,
      if (rsvpStatus != null) 'rsvp_status': rsvpStatus,
      if (rsvpSentAt != null) 'rsvp_sent_at': rsvpSentAt,
      if (rsvpRespondedAt != null) 'rsvp_responded_at': rsvpRespondedAt,
      if (whatsappStatus != null) 'whatsapp_status': whatsappStatus,
      if (whatsappError != null) 'whatsapp_error': whatsappError,
      if (whatsappSentAt != null) 'whatsapp_sent_at': whatsappSentAt,
      if (whatsappDeliveredAt != null)
        'whatsapp_delivered_at': whatsappDeliveredAt,
      if (whatsappReadAt != null) 'whatsapp_read_at': whatsappReadAt,
      if (whatsappFailedAt != null) 'whatsapp_failed_at': whatsappFailedAt,
      if (rsvpSource != null) 'rsvp_source': rsvpSource,
      if (doNotMessage != null) 'do_not_message': doNotMessage,
      if (tableId != null) 'table_id': tableId,
      if (tableNumber != null) 'table_number': tableNumber,
      if (isCheckedIn != null) 'is_checked_in': isCheckedIn,
      if (source != null) 'source': source,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EventGuestsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? eventId,
    Value<int?>? guestId,
    Value<String>? name,
    Value<String>? phone,
    Value<String>? snapshotName,
    Value<String>? snapshotPhone,
    Value<int>? allowedCompanions,
    Value<int>? confirmedCompanions,
    Value<String>? qrToken,
    Value<String>? rsvpToken,
    Value<String>? rsvpStatus,
    Value<DateTime?>? rsvpSentAt,
    Value<DateTime?>? rsvpRespondedAt,
    Value<String>? whatsappStatus,
    Value<String>? whatsappError,
    Value<DateTime?>? whatsappSentAt,
    Value<DateTime?>? whatsappDeliveredAt,
    Value<DateTime?>? whatsappReadAt,
    Value<DateTime?>? whatsappFailedAt,
    Value<String>? rsvpSource,
    Value<bool>? doNotMessage,
    Value<int?>? tableId,
    Value<String?>? tableNumber,
    Value<bool>? isCheckedIn,
    Value<String>? source,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return EventGuestsTableCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      guestId: guestId ?? this.guestId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      snapshotName: snapshotName ?? this.snapshotName,
      snapshotPhone: snapshotPhone ?? this.snapshotPhone,
      allowedCompanions: allowedCompanions ?? this.allowedCompanions,
      confirmedCompanions: confirmedCompanions ?? this.confirmedCompanions,
      qrToken: qrToken ?? this.qrToken,
      rsvpToken: rsvpToken ?? this.rsvpToken,
      rsvpStatus: rsvpStatus ?? this.rsvpStatus,
      rsvpSentAt: rsvpSentAt ?? this.rsvpSentAt,
      rsvpRespondedAt: rsvpRespondedAt ?? this.rsvpRespondedAt,
      whatsappStatus: whatsappStatus ?? this.whatsappStatus,
      whatsappError: whatsappError ?? this.whatsappError,
      whatsappSentAt: whatsappSentAt ?? this.whatsappSentAt,
      whatsappDeliveredAt: whatsappDeliveredAt ?? this.whatsappDeliveredAt,
      whatsappReadAt: whatsappReadAt ?? this.whatsappReadAt,
      whatsappFailedAt: whatsappFailedAt ?? this.whatsappFailedAt,
      rsvpSource: rsvpSource ?? this.rsvpSource,
      doNotMessage: doNotMessage ?? this.doNotMessage,
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      source: source ?? this.source,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (guestId.present) {
      map['guest_id'] = Variable<int>(guestId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (snapshotName.present) {
      map['snapshot_name'] = Variable<String>(snapshotName.value);
    }
    if (snapshotPhone.present) {
      map['snapshot_phone'] = Variable<String>(snapshotPhone.value);
    }
    if (allowedCompanions.present) {
      map['allowed_companions'] = Variable<int>(allowedCompanions.value);
    }
    if (confirmedCompanions.present) {
      map['confirmed_companions'] = Variable<int>(confirmedCompanions.value);
    }
    if (qrToken.present) {
      map['qr_token'] = Variable<String>(qrToken.value);
    }
    if (rsvpToken.present) {
      map['rsvp_token'] = Variable<String>(rsvpToken.value);
    }
    if (rsvpStatus.present) {
      map['rsvp_status'] = Variable<String>(rsvpStatus.value);
    }
    if (rsvpSentAt.present) {
      map['rsvp_sent_at'] = Variable<DateTime>(rsvpSentAt.value);
    }
    if (rsvpRespondedAt.present) {
      map['rsvp_responded_at'] = Variable<DateTime>(rsvpRespondedAt.value);
    }
    if (whatsappStatus.present) {
      map['whatsapp_status'] = Variable<String>(whatsappStatus.value);
    }
    if (whatsappError.present) {
      map['whatsapp_error'] = Variable<String>(whatsappError.value);
    }
    if (whatsappSentAt.present) {
      map['whatsapp_sent_at'] = Variable<DateTime>(whatsappSentAt.value);
    }
    if (whatsappDeliveredAt.present) {
      map['whatsapp_delivered_at'] = Variable<DateTime>(
        whatsappDeliveredAt.value,
      );
    }
    if (whatsappReadAt.present) {
      map['whatsapp_read_at'] = Variable<DateTime>(whatsappReadAt.value);
    }
    if (whatsappFailedAt.present) {
      map['whatsapp_failed_at'] = Variable<DateTime>(whatsappFailedAt.value);
    }
    if (rsvpSource.present) {
      map['rsvp_source'] = Variable<String>(rsvpSource.value);
    }
    if (doNotMessage.present) {
      map['do_not_message'] = Variable<bool>(doNotMessage.value);
    }
    if (tableId.present) {
      map['table_id'] = Variable<int>(tableId.value);
    }
    if (tableNumber.present) {
      map['table_number'] = Variable<String>(tableNumber.value);
    }
    if (isCheckedIn.present) {
      map['is_checked_in'] = Variable<bool>(isCheckedIn.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventGuestsTableCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('guestId: $guestId, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('snapshotName: $snapshotName, ')
          ..write('snapshotPhone: $snapshotPhone, ')
          ..write('allowedCompanions: $allowedCompanions, ')
          ..write('confirmedCompanions: $confirmedCompanions, ')
          ..write('qrToken: $qrToken, ')
          ..write('rsvpToken: $rsvpToken, ')
          ..write('rsvpStatus: $rsvpStatus, ')
          ..write('rsvpSentAt: $rsvpSentAt, ')
          ..write('rsvpRespondedAt: $rsvpRespondedAt, ')
          ..write('whatsappStatus: $whatsappStatus, ')
          ..write('whatsappError: $whatsappError, ')
          ..write('whatsappSentAt: $whatsappSentAt, ')
          ..write('whatsappDeliveredAt: $whatsappDeliveredAt, ')
          ..write('whatsappReadAt: $whatsappReadAt, ')
          ..write('whatsappFailedAt: $whatsappFailedAt, ')
          ..write('rsvpSource: $rsvpSource, ')
          ..write('doNotMessage: $doNotMessage, ')
          ..write('tableId: $tableId, ')
          ..write('tableNumber: $tableNumber, ')
          ..write('isCheckedIn: $isCheckedIn, ')
          ..write('source: $source, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $TasksTableTable extends TasksTable
    with TableInfo<$TasksTableTable, LocalTask> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _assignedToIdMeta = const VerificationMeta(
    'assignedToId',
  );
  @override
  late final GeneratedColumn<int> assignedToId = GeneratedColumn<int>(
    'assigned_to_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCompletedMeta = const VerificationMeta(
    'isCompleted',
  );
  @override
  late final GeneratedColumn<bool> isCompleted = GeneratedColumn<bool>(
    'is_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<String> priority = GeneratedColumn<String>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('medium'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    title,
    description,
    assignedToId,
    dueDate,
    isCompleted,
    completedAt,
    priority,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTask> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('assigned_to_id')) {
      context.handle(
        _assignedToIdMeta,
        assignedToId.isAcceptableOrUnknown(
          data['assigned_to_id']!,
          _assignedToIdMeta,
        ),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('is_completed')) {
      context.handle(
        _isCompletedMeta,
        isCompleted.isAcceptableOrUnknown(
          data['is_completed']!,
          _isCompletedMeta,
        ),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTask map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTask(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      assignedToId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}assigned_to_id'],
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      isCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_completed'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $TasksTableTable createAlias(String alias) {
    return $TasksTableTable(attachedDatabase, alias);
  }
}

class LocalTask extends DataClass implements Insertable<LocalTask> {
  final int id;
  final int eventId;
  final String title;
  final String description;
  final int? assignedToId;
  final DateTime? dueDate;
  final bool isCompleted;
  final DateTime? completedAt;
  final String priority;
  final int version;
  final DateTime? updatedAt;
  const LocalTask({
    required this.id,
    required this.eventId,
    required this.title,
    required this.description,
    this.assignedToId,
    this.dueDate,
    required this.isCompleted,
    this.completedAt,
    required this.priority,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<int>(eventId);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || assignedToId != null) {
      map['assigned_to_id'] = Variable<int>(assignedToId);
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    map['is_completed'] = Variable<bool>(isCompleted);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['priority'] = Variable<String>(priority);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  TasksTableCompanion toCompanion(bool nullToAbsent) {
    return TasksTableCompanion(
      id: Value(id),
      eventId: Value(eventId),
      title: Value(title),
      description: Value(description),
      assignedToId: assignedToId == null && nullToAbsent
          ? const Value.absent()
          : Value(assignedToId),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      isCompleted: Value(isCompleted),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      priority: Value(priority),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalTask.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTask(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<int>(json['eventId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      assignedToId: serializer.fromJson<int?>(json['assignedToId']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      isCompleted: serializer.fromJson<bool>(json['isCompleted']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      priority: serializer.fromJson<String>(json['priority']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<int>(eventId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'assignedToId': serializer.toJson<int?>(assignedToId),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'isCompleted': serializer.toJson<bool>(isCompleted),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'priority': serializer.toJson<String>(priority),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalTask copyWith({
    int? id,
    int? eventId,
    String? title,
    String? description,
    Value<int?> assignedToId = const Value.absent(),
    Value<DateTime?> dueDate = const Value.absent(),
    bool? isCompleted,
    Value<DateTime?> completedAt = const Value.absent(),
    String? priority,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalTask(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    title: title ?? this.title,
    description: description ?? this.description,
    assignedToId: assignedToId.present ? assignedToId.value : this.assignedToId,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    isCompleted: isCompleted ?? this.isCompleted,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    priority: priority ?? this.priority,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalTask copyWithCompanion(TasksTableCompanion data) {
    return LocalTask(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      assignedToId: data.assignedToId.present
          ? data.assignedToId.value
          : this.assignedToId,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      isCompleted: data.isCompleted.present
          ? data.isCompleted.value
          : this.isCompleted,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      priority: data.priority.present ? data.priority.value : this.priority,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTask(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('assignedToId: $assignedToId, ')
          ..write('dueDate: $dueDate, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('completedAt: $completedAt, ')
          ..write('priority: $priority, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    eventId,
    title,
    description,
    assignedToId,
    dueDate,
    isCompleted,
    completedAt,
    priority,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTask &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.title == this.title &&
          other.description == this.description &&
          other.assignedToId == this.assignedToId &&
          other.dueDate == this.dueDate &&
          other.isCompleted == this.isCompleted &&
          other.completedAt == this.completedAt &&
          other.priority == this.priority &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class TasksTableCompanion extends UpdateCompanion<LocalTask> {
  final Value<int> id;
  final Value<int> eventId;
  final Value<String> title;
  final Value<String> description;
  final Value<int?> assignedToId;
  final Value<DateTime?> dueDate;
  final Value<bool> isCompleted;
  final Value<DateTime?> completedAt;
  final Value<String> priority;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const TasksTableCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.assignedToId = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.priority = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TasksTableCompanion.insert({
    this.id = const Value.absent(),
    required int eventId,
    required String title,
    this.description = const Value.absent(),
    this.assignedToId = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.priority = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : eventId = Value(eventId),
       title = Value(title);
  static Insertable<LocalTask> custom({
    Expression<int>? id,
    Expression<int>? eventId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? assignedToId,
    Expression<DateTime>? dueDate,
    Expression<bool>? isCompleted,
    Expression<DateTime>? completedAt,
    Expression<String>? priority,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (assignedToId != null) 'assigned_to_id': assignedToId,
      if (dueDate != null) 'due_date': dueDate,
      if (isCompleted != null) 'is_completed': isCompleted,
      if (completedAt != null) 'completed_at': completedAt,
      if (priority != null) 'priority': priority,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TasksTableCompanion copyWith({
    Value<int>? id,
    Value<int>? eventId,
    Value<String>? title,
    Value<String>? description,
    Value<int?>? assignedToId,
    Value<DateTime?>? dueDate,
    Value<bool>? isCompleted,
    Value<DateTime?>? completedAt,
    Value<String>? priority,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return TasksTableCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedToId: assignedToId ?? this.assignedToId,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      priority: priority ?? this.priority,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (assignedToId.present) {
      map['assigned_to_id'] = Variable<int>(assignedToId.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (isCompleted.present) {
      map['is_completed'] = Variable<bool>(isCompleted.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(priority.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksTableCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('assignedToId: $assignedToId, ')
          ..write('dueDate: $dueDate, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('completedAt: $completedAt, ')
          ..write('priority: $priority, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $StaffShiftsTableTable extends StaffShiftsTable
    with TableInfo<$StaffShiftsTableTable, LocalStaffShift> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StaffShiftsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _staffIdMeta = const VerificationMeta(
    'staffId',
  );
  @override
  late final GeneratedColumn<int> staffId = GeneratedColumn<int>(
    'staff_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gateNameMeta = const VerificationMeta(
    'gateName',
  );
  @override
  late final GeneratedColumn<String> gateName = GeneratedColumn<String>(
    'gate_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  @override
  late final GeneratedColumn<DateTime> startTime = GeneratedColumn<DateTime>(
    'start_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endTimeMeta = const VerificationMeta(
    'endTime',
  );
  @override
  late final GeneratedColumn<DateTime> endTime = GeneratedColumn<DateTime>(
    'end_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _instructionsMeta = const VerificationMeta(
    'instructions',
  );
  @override
  late final GeneratedColumn<String> instructions = GeneratedColumn<String>(
    'instructions',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    staffId,
    gateName,
    startTime,
    endTime,
    instructions,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'staff_shifts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalStaffShift> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('staff_id')) {
      context.handle(
        _staffIdMeta,
        staffId.isAcceptableOrUnknown(data['staff_id']!, _staffIdMeta),
      );
    } else if (isInserting) {
      context.missing(_staffIdMeta);
    }
    if (data.containsKey('gate_name')) {
      context.handle(
        _gateNameMeta,
        gateName.isAcceptableOrUnknown(data['gate_name']!, _gateNameMeta),
      );
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_startTimeMeta);
    }
    if (data.containsKey('end_time')) {
      context.handle(
        _endTimeMeta,
        endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_endTimeMeta);
    }
    if (data.containsKey('instructions')) {
      context.handle(
        _instructionsMeta,
        instructions.isAcceptableOrUnknown(
          data['instructions']!,
          _instructionsMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalStaffShift map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStaffShift(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      staffId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}staff_id'],
      )!,
      gateName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gate_name'],
      )!,
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_time'],
      )!,
      endTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_time'],
      )!,
      instructions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instructions'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $StaffShiftsTableTable createAlias(String alias) {
    return $StaffShiftsTableTable(attachedDatabase, alias);
  }
}

class LocalStaffShift extends DataClass implements Insertable<LocalStaffShift> {
  final int id;
  final int eventId;
  final int staffId;
  final String gateName;
  final DateTime startTime;
  final DateTime endTime;
  final String instructions;
  final int version;
  final DateTime? updatedAt;
  const LocalStaffShift({
    required this.id,
    required this.eventId,
    required this.staffId,
    required this.gateName,
    required this.startTime,
    required this.endTime,
    required this.instructions,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<int>(eventId);
    map['staff_id'] = Variable<int>(staffId);
    map['gate_name'] = Variable<String>(gateName);
    map['start_time'] = Variable<DateTime>(startTime);
    map['end_time'] = Variable<DateTime>(endTime);
    map['instructions'] = Variable<String>(instructions);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  StaffShiftsTableCompanion toCompanion(bool nullToAbsent) {
    return StaffShiftsTableCompanion(
      id: Value(id),
      eventId: Value(eventId),
      staffId: Value(staffId),
      gateName: Value(gateName),
      startTime: Value(startTime),
      endTime: Value(endTime),
      instructions: Value(instructions),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalStaffShift.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStaffShift(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<int>(json['eventId']),
      staffId: serializer.fromJson<int>(json['staffId']),
      gateName: serializer.fromJson<String>(json['gateName']),
      startTime: serializer.fromJson<DateTime>(json['startTime']),
      endTime: serializer.fromJson<DateTime>(json['endTime']),
      instructions: serializer.fromJson<String>(json['instructions']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<int>(eventId),
      'staffId': serializer.toJson<int>(staffId),
      'gateName': serializer.toJson<String>(gateName),
      'startTime': serializer.toJson<DateTime>(startTime),
      'endTime': serializer.toJson<DateTime>(endTime),
      'instructions': serializer.toJson<String>(instructions),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalStaffShift copyWith({
    int? id,
    int? eventId,
    int? staffId,
    String? gateName,
    DateTime? startTime,
    DateTime? endTime,
    String? instructions,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalStaffShift(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    staffId: staffId ?? this.staffId,
    gateName: gateName ?? this.gateName,
    startTime: startTime ?? this.startTime,
    endTime: endTime ?? this.endTime,
    instructions: instructions ?? this.instructions,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalStaffShift copyWithCompanion(StaffShiftsTableCompanion data) {
    return LocalStaffShift(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      staffId: data.staffId.present ? data.staffId.value : this.staffId,
      gateName: data.gateName.present ? data.gateName.value : this.gateName,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      instructions: data.instructions.present
          ? data.instructions.value
          : this.instructions,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStaffShift(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('staffId: $staffId, ')
          ..write('gateName: $gateName, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('instructions: $instructions, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    eventId,
    staffId,
    gateName,
    startTime,
    endTime,
    instructions,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStaffShift &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.staffId == this.staffId &&
          other.gateName == this.gateName &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.instructions == this.instructions &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class StaffShiftsTableCompanion extends UpdateCompanion<LocalStaffShift> {
  final Value<int> id;
  final Value<int> eventId;
  final Value<int> staffId;
  final Value<String> gateName;
  final Value<DateTime> startTime;
  final Value<DateTime> endTime;
  final Value<String> instructions;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const StaffShiftsTableCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.staffId = const Value.absent(),
    this.gateName = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.instructions = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  StaffShiftsTableCompanion.insert({
    this.id = const Value.absent(),
    required int eventId,
    required int staffId,
    this.gateName = const Value.absent(),
    required DateTime startTime,
    required DateTime endTime,
    this.instructions = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : eventId = Value(eventId),
       staffId = Value(staffId),
       startTime = Value(startTime),
       endTime = Value(endTime);
  static Insertable<LocalStaffShift> custom({
    Expression<int>? id,
    Expression<int>? eventId,
    Expression<int>? staffId,
    Expression<String>? gateName,
    Expression<DateTime>? startTime,
    Expression<DateTime>? endTime,
    Expression<String>? instructions,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (staffId != null) 'staff_id': staffId,
      if (gateName != null) 'gate_name': gateName,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (instructions != null) 'instructions': instructions,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  StaffShiftsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? eventId,
    Value<int>? staffId,
    Value<String>? gateName,
    Value<DateTime>? startTime,
    Value<DateTime>? endTime,
    Value<String>? instructions,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return StaffShiftsTableCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      staffId: staffId ?? this.staffId,
      gateName: gateName ?? this.gateName,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      instructions: instructions ?? this.instructions,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (staffId.present) {
      map['staff_id'] = Variable<int>(staffId.value);
    }
    if (gateName.present) {
      map['gate_name'] = Variable<String>(gateName.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<DateTime>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<DateTime>(endTime.value);
    }
    if (instructions.present) {
      map['instructions'] = Variable<String>(instructions.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StaffShiftsTableCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('staffId: $staffId, ')
          ..write('gateName: $gateName, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('instructions: $instructions, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $StaffTableTable extends StaffTable
    with TableInfo<$StaffTableTable, LocalStaff> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StaffTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneNumberMeta = const VerificationMeta(
    'phoneNumber',
  );
  @override
  late final GeneratedColumn<String> phoneNumber = GeneratedColumn<String>(
    'phone_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('staff'),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('invited'),
  );
  static const VerificationMeta _assignedEventsCountMeta =
      const VerificationMeta('assignedEventsCount');
  @override
  late final GeneratedColumn<int> assignedEventsCount = GeneratedColumn<int>(
    'assigned_events_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _assignedEventIdsMeta = const VerificationMeta(
    'assignedEventIds',
  );
  @override
  late final GeneratedColumn<String> assignedEventIds = GeneratedColumn<String>(
    'assigned_event_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _invitedAtMeta = const VerificationMeta(
    'invitedAt',
  );
  @override
  late final GeneratedColumn<DateTime> invitedAt = GeneratedColumn<DateTime>(
    'invited_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastLoginMeta = const VerificationMeta(
    'lastLogin',
  );
  @override
  late final GeneratedColumn<DateTime> lastLogin = GeneratedColumn<DateTime>(
    'last_login',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _disabledAtMeta = const VerificationMeta(
    'disabledAt',
  );
  @override
  late final GeneratedColumn<DateTime> disabledAt = GeneratedColumn<DateTime>(
    'disabled_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mustChangePasswordMeta =
      const VerificationMeta('mustChangePassword');
  @override
  late final GeneratedColumn<bool> mustChangePassword = GeneratedColumn<bool>(
    'must_change_password',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("must_change_password" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    username,
    email,
    fullName,
    phoneNumber,
    role,
    isActive,
    status,
    assignedEventsCount,
    assignedEventIds,
    invitedAt,
    lastLogin,
    disabledAt,
    createdAt,
    mustChangePassword,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'staff';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalStaff> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('phone_number')) {
      context.handle(
        _phoneNumberMeta,
        phoneNumber.isAcceptableOrUnknown(
          data['phone_number']!,
          _phoneNumberMeta,
        ),
      );
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('assigned_events_count')) {
      context.handle(
        _assignedEventsCountMeta,
        assignedEventsCount.isAcceptableOrUnknown(
          data['assigned_events_count']!,
          _assignedEventsCountMeta,
        ),
      );
    }
    if (data.containsKey('assigned_event_ids')) {
      context.handle(
        _assignedEventIdsMeta,
        assignedEventIds.isAcceptableOrUnknown(
          data['assigned_event_ids']!,
          _assignedEventIdsMeta,
        ),
      );
    }
    if (data.containsKey('invited_at')) {
      context.handle(
        _invitedAtMeta,
        invitedAt.isAcceptableOrUnknown(data['invited_at']!, _invitedAtMeta),
      );
    }
    if (data.containsKey('last_login')) {
      context.handle(
        _lastLoginMeta,
        lastLogin.isAcceptableOrUnknown(data['last_login']!, _lastLoginMeta),
      );
    }
    if (data.containsKey('disabled_at')) {
      context.handle(
        _disabledAtMeta,
        disabledAt.isAcceptableOrUnknown(data['disabled_at']!, _disabledAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('must_change_password')) {
      context.handle(
        _mustChangePasswordMeta,
        mustChangePassword.isAcceptableOrUnknown(
          data['must_change_password']!,
          _mustChangePasswordMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalStaff map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStaff(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      phoneNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone_number'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      assignedEventsCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}assigned_events_count'],
      )!,
      assignedEventIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assigned_event_ids'],
      )!,
      invitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}invited_at'],
      ),
      lastLogin: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_login'],
      ),
      disabledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}disabled_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
      mustChangePassword: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}must_change_password'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $StaffTableTable createAlias(String alias) {
    return $StaffTableTable(attachedDatabase, alias);
  }
}

class LocalStaff extends DataClass implements Insertable<LocalStaff> {
  final int id;
  final String username;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String role;
  final bool isActive;
  final String status;
  final int assignedEventsCount;
  final String assignedEventIds;
  final DateTime? invitedAt;
  final DateTime? lastLogin;
  final DateTime? disabledAt;
  final DateTime? createdAt;
  final bool mustChangePassword;
  final int version;
  final DateTime? updatedAt;
  const LocalStaff({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.phoneNumber,
    required this.role,
    required this.isActive,
    required this.status,
    required this.assignedEventsCount,
    required this.assignedEventIds,
    this.invitedAt,
    this.lastLogin,
    this.disabledAt,
    this.createdAt,
    required this.mustChangePassword,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['username'] = Variable<String>(username);
    map['email'] = Variable<String>(email);
    map['full_name'] = Variable<String>(fullName);
    map['phone_number'] = Variable<String>(phoneNumber);
    map['role'] = Variable<String>(role);
    map['is_active'] = Variable<bool>(isActive);
    map['status'] = Variable<String>(status);
    map['assigned_events_count'] = Variable<int>(assignedEventsCount);
    map['assigned_event_ids'] = Variable<String>(assignedEventIds);
    if (!nullToAbsent || invitedAt != null) {
      map['invited_at'] = Variable<DateTime>(invitedAt);
    }
    if (!nullToAbsent || lastLogin != null) {
      map['last_login'] = Variable<DateTime>(lastLogin);
    }
    if (!nullToAbsent || disabledAt != null) {
      map['disabled_at'] = Variable<DateTime>(disabledAt);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    map['must_change_password'] = Variable<bool>(mustChangePassword);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  StaffTableCompanion toCompanion(bool nullToAbsent) {
    return StaffTableCompanion(
      id: Value(id),
      username: Value(username),
      email: Value(email),
      fullName: Value(fullName),
      phoneNumber: Value(phoneNumber),
      role: Value(role),
      isActive: Value(isActive),
      status: Value(status),
      assignedEventsCount: Value(assignedEventsCount),
      assignedEventIds: Value(assignedEventIds),
      invitedAt: invitedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(invitedAt),
      lastLogin: lastLogin == null && nullToAbsent
          ? const Value.absent()
          : Value(lastLogin),
      disabledAt: disabledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(disabledAt),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      mustChangePassword: Value(mustChangePassword),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalStaff.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStaff(
      id: serializer.fromJson<int>(json['id']),
      username: serializer.fromJson<String>(json['username']),
      email: serializer.fromJson<String>(json['email']),
      fullName: serializer.fromJson<String>(json['fullName']),
      phoneNumber: serializer.fromJson<String>(json['phoneNumber']),
      role: serializer.fromJson<String>(json['role']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      status: serializer.fromJson<String>(json['status']),
      assignedEventsCount: serializer.fromJson<int>(
        json['assignedEventsCount'],
      ),
      assignedEventIds: serializer.fromJson<String>(json['assignedEventIds']),
      invitedAt: serializer.fromJson<DateTime?>(json['invitedAt']),
      lastLogin: serializer.fromJson<DateTime?>(json['lastLogin']),
      disabledAt: serializer.fromJson<DateTime?>(json['disabledAt']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      mustChangePassword: serializer.fromJson<bool>(json['mustChangePassword']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'username': serializer.toJson<String>(username),
      'email': serializer.toJson<String>(email),
      'fullName': serializer.toJson<String>(fullName),
      'phoneNumber': serializer.toJson<String>(phoneNumber),
      'role': serializer.toJson<String>(role),
      'isActive': serializer.toJson<bool>(isActive),
      'status': serializer.toJson<String>(status),
      'assignedEventsCount': serializer.toJson<int>(assignedEventsCount),
      'assignedEventIds': serializer.toJson<String>(assignedEventIds),
      'invitedAt': serializer.toJson<DateTime?>(invitedAt),
      'lastLogin': serializer.toJson<DateTime?>(lastLogin),
      'disabledAt': serializer.toJson<DateTime?>(disabledAt),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'mustChangePassword': serializer.toJson<bool>(mustChangePassword),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalStaff copyWith({
    int? id,
    String? username,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? role,
    bool? isActive,
    String? status,
    int? assignedEventsCount,
    String? assignedEventIds,
    Value<DateTime?> invitedAt = const Value.absent(),
    Value<DateTime?> lastLogin = const Value.absent(),
    Value<DateTime?> disabledAt = const Value.absent(),
    Value<DateTime?> createdAt = const Value.absent(),
    bool? mustChangePassword,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalStaff(
    id: id ?? this.id,
    username: username ?? this.username,
    email: email ?? this.email,
    fullName: fullName ?? this.fullName,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    role: role ?? this.role,
    isActive: isActive ?? this.isActive,
    status: status ?? this.status,
    assignedEventsCount: assignedEventsCount ?? this.assignedEventsCount,
    assignedEventIds: assignedEventIds ?? this.assignedEventIds,
    invitedAt: invitedAt.present ? invitedAt.value : this.invitedAt,
    lastLogin: lastLogin.present ? lastLogin.value : this.lastLogin,
    disabledAt: disabledAt.present ? disabledAt.value : this.disabledAt,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalStaff copyWithCompanion(StaffTableCompanion data) {
    return LocalStaff(
      id: data.id.present ? data.id.value : this.id,
      username: data.username.present ? data.username.value : this.username,
      email: data.email.present ? data.email.value : this.email,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      phoneNumber: data.phoneNumber.present
          ? data.phoneNumber.value
          : this.phoneNumber,
      role: data.role.present ? data.role.value : this.role,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      status: data.status.present ? data.status.value : this.status,
      assignedEventsCount: data.assignedEventsCount.present
          ? data.assignedEventsCount.value
          : this.assignedEventsCount,
      assignedEventIds: data.assignedEventIds.present
          ? data.assignedEventIds.value
          : this.assignedEventIds,
      invitedAt: data.invitedAt.present ? data.invitedAt.value : this.invitedAt,
      lastLogin: data.lastLogin.present ? data.lastLogin.value : this.lastLogin,
      disabledAt: data.disabledAt.present
          ? data.disabledAt.value
          : this.disabledAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      mustChangePassword: data.mustChangePassword.present
          ? data.mustChangePassword.value
          : this.mustChangePassword,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStaff(')
          ..write('id: $id, ')
          ..write('username: $username, ')
          ..write('email: $email, ')
          ..write('fullName: $fullName, ')
          ..write('phoneNumber: $phoneNumber, ')
          ..write('role: $role, ')
          ..write('isActive: $isActive, ')
          ..write('status: $status, ')
          ..write('assignedEventsCount: $assignedEventsCount, ')
          ..write('assignedEventIds: $assignedEventIds, ')
          ..write('invitedAt: $invitedAt, ')
          ..write('lastLogin: $lastLogin, ')
          ..write('disabledAt: $disabledAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('mustChangePassword: $mustChangePassword, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    username,
    email,
    fullName,
    phoneNumber,
    role,
    isActive,
    status,
    assignedEventsCount,
    assignedEventIds,
    invitedAt,
    lastLogin,
    disabledAt,
    createdAt,
    mustChangePassword,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStaff &&
          other.id == this.id &&
          other.username == this.username &&
          other.email == this.email &&
          other.fullName == this.fullName &&
          other.phoneNumber == this.phoneNumber &&
          other.role == this.role &&
          other.isActive == this.isActive &&
          other.status == this.status &&
          other.assignedEventsCount == this.assignedEventsCount &&
          other.assignedEventIds == this.assignedEventIds &&
          other.invitedAt == this.invitedAt &&
          other.lastLogin == this.lastLogin &&
          other.disabledAt == this.disabledAt &&
          other.createdAt == this.createdAt &&
          other.mustChangePassword == this.mustChangePassword &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class StaffTableCompanion extends UpdateCompanion<LocalStaff> {
  final Value<int> id;
  final Value<String> username;
  final Value<String> email;
  final Value<String> fullName;
  final Value<String> phoneNumber;
  final Value<String> role;
  final Value<bool> isActive;
  final Value<String> status;
  final Value<int> assignedEventsCount;
  final Value<String> assignedEventIds;
  final Value<DateTime?> invitedAt;
  final Value<DateTime?> lastLogin;
  final Value<DateTime?> disabledAt;
  final Value<DateTime?> createdAt;
  final Value<bool> mustChangePassword;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const StaffTableCompanion({
    this.id = const Value.absent(),
    this.username = const Value.absent(),
    this.email = const Value.absent(),
    this.fullName = const Value.absent(),
    this.phoneNumber = const Value.absent(),
    this.role = const Value.absent(),
    this.isActive = const Value.absent(),
    this.status = const Value.absent(),
    this.assignedEventsCount = const Value.absent(),
    this.assignedEventIds = const Value.absent(),
    this.invitedAt = const Value.absent(),
    this.lastLogin = const Value.absent(),
    this.disabledAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.mustChangePassword = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  StaffTableCompanion.insert({
    this.id = const Value.absent(),
    this.username = const Value.absent(),
    this.email = const Value.absent(),
    required String fullName,
    this.phoneNumber = const Value.absent(),
    this.role = const Value.absent(),
    this.isActive = const Value.absent(),
    this.status = const Value.absent(),
    this.assignedEventsCount = const Value.absent(),
    this.assignedEventIds = const Value.absent(),
    this.invitedAt = const Value.absent(),
    this.lastLogin = const Value.absent(),
    this.disabledAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.mustChangePassword = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : fullName = Value(fullName);
  static Insertable<LocalStaff> custom({
    Expression<int>? id,
    Expression<String>? username,
    Expression<String>? email,
    Expression<String>? fullName,
    Expression<String>? phoneNumber,
    Expression<String>? role,
    Expression<bool>? isActive,
    Expression<String>? status,
    Expression<int>? assignedEventsCount,
    Expression<String>? assignedEventIds,
    Expression<DateTime>? invitedAt,
    Expression<DateTime>? lastLogin,
    Expression<DateTime>? disabledAt,
    Expression<DateTime>? createdAt,
    Expression<bool>? mustChangePassword,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (username != null) 'username': username,
      if (email != null) 'email': email,
      if (fullName != null) 'full_name': fullName,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (role != null) 'role': role,
      if (isActive != null) 'is_active': isActive,
      if (status != null) 'status': status,
      if (assignedEventsCount != null)
        'assigned_events_count': assignedEventsCount,
      if (assignedEventIds != null) 'assigned_event_ids': assignedEventIds,
      if (invitedAt != null) 'invited_at': invitedAt,
      if (lastLogin != null) 'last_login': lastLogin,
      if (disabledAt != null) 'disabled_at': disabledAt,
      if (createdAt != null) 'created_at': createdAt,
      if (mustChangePassword != null)
        'must_change_password': mustChangePassword,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  StaffTableCompanion copyWith({
    Value<int>? id,
    Value<String>? username,
    Value<String>? email,
    Value<String>? fullName,
    Value<String>? phoneNumber,
    Value<String>? role,
    Value<bool>? isActive,
    Value<String>? status,
    Value<int>? assignedEventsCount,
    Value<String>? assignedEventIds,
    Value<DateTime?>? invitedAt,
    Value<DateTime?>? lastLogin,
    Value<DateTime?>? disabledAt,
    Value<DateTime?>? createdAt,
    Value<bool>? mustChangePassword,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return StaffTableCompanion(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      status: status ?? this.status,
      assignedEventsCount: assignedEventsCount ?? this.assignedEventsCount,
      assignedEventIds: assignedEventIds ?? this.assignedEventIds,
      invitedAt: invitedAt ?? this.invitedAt,
      lastLogin: lastLogin ?? this.lastLogin,
      disabledAt: disabledAt ?? this.disabledAt,
      createdAt: createdAt ?? this.createdAt,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (phoneNumber.present) {
      map['phone_number'] = Variable<String>(phoneNumber.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (assignedEventsCount.present) {
      map['assigned_events_count'] = Variable<int>(assignedEventsCount.value);
    }
    if (assignedEventIds.present) {
      map['assigned_event_ids'] = Variable<String>(assignedEventIds.value);
    }
    if (invitedAt.present) {
      map['invited_at'] = Variable<DateTime>(invitedAt.value);
    }
    if (lastLogin.present) {
      map['last_login'] = Variable<DateTime>(lastLogin.value);
    }
    if (disabledAt.present) {
      map['disabled_at'] = Variable<DateTime>(disabledAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (mustChangePassword.present) {
      map['must_change_password'] = Variable<bool>(mustChangePassword.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StaffTableCompanion(')
          ..write('id: $id, ')
          ..write('username: $username, ')
          ..write('email: $email, ')
          ..write('fullName: $fullName, ')
          ..write('phoneNumber: $phoneNumber, ')
          ..write('role: $role, ')
          ..write('isActive: $isActive, ')
          ..write('status: $status, ')
          ..write('assignedEventsCount: $assignedEventsCount, ')
          ..write('assignedEventIds: $assignedEventIds, ')
          ..write('invitedAt: $invitedAt, ')
          ..write('lastLogin: $lastLogin, ')
          ..write('disabledAt: $disabledAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('mustChangePassword: $mustChangePassword, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $MyEventAssignmentsTableTable extends MyEventAssignmentsTable
    with TableInfo<$MyEventAssignmentsTableTable, LocalEventAssignment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MyEventAssignmentsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _staffIdMeta = const VerificationMeta(
    'staffId',
  );
  @override
  late final GeneratedColumn<int> staffId = GeneratedColumn<int>(
    'staff_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capabilitiesMeta = const VerificationMeta(
    'capabilities',
  );
  @override
  late final GeneratedColumn<String> capabilities = GeneratedColumn<String>(
    'capabilities',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _gateNameMeta = const VerificationMeta(
    'gateName',
  );
  @override
  late final GeneratedColumn<String> gateName = GeneratedColumn<String>(
    'gate_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _shiftStartMeta = const VerificationMeta(
    'shiftStart',
  );
  @override
  late final GeneratedColumn<DateTime> shiftStart = GeneratedColumn<DateTime>(
    'shift_start',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shiftEndMeta = const VerificationMeta(
    'shiftEnd',
  );
  @override
  late final GeneratedColumn<DateTime> shiftEnd = GeneratedColumn<DateTime>(
    'shift_end',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instructionsMeta = const VerificationMeta(
    'instructions',
  );
  @override
  late final GeneratedColumn<String> instructions = GeneratedColumn<String>(
    'instructions',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _responseStatusMeta = const VerificationMeta(
    'responseStatus',
  );
  @override
  late final GeneratedColumn<String> responseStatus = GeneratedColumn<String>(
    'response_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('accepted'),
  );
  static const VerificationMeta _declineReasonCodeMeta = const VerificationMeta(
    'declineReasonCode',
  );
  @override
  late final GeneratedColumn<String> declineReasonCode =
      GeneratedColumn<String>(
        'decline_reason_code',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _declineNoteMeta = const VerificationMeta(
    'declineNote',
  );
  @override
  late final GeneratedColumn<String> declineNote = GeneratedColumn<String>(
    'decline_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _declinedAtMeta = const VerificationMeta(
    'declinedAt',
  );
  @override
  late final GeneratedColumn<DateTime> declinedAt = GeneratedColumn<DateTime>(
    'declined_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _respondedAtMeta = const VerificationMeta(
    'respondedAt',
  );
  @override
  late final GeneratedColumn<DateTime> respondedAt = GeneratedColumn<DateTime>(
    'responded_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notifiedAtMeta = const VerificationMeta(
    'notifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> notifiedAt = GeneratedColumn<DateTime>(
    'notified_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seenAtMeta = const VerificationMeta('seenAt');
  @override
  late final GeneratedColumn<DateTime> seenAt = GeneratedColumn<DateTime>(
    'seen_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _acceptedAtMeta = const VerificationMeta(
    'acceptedAt',
  );
  @override
  late final GeneratedColumn<DateTime> acceptedAt = GeneratedColumn<DateTime>(
    'accepted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _staffNameMeta = const VerificationMeta(
    'staffName',
  );
  @override
  late final GeneratedColumn<String> staffName = GeneratedColumn<String>(
    'staff_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _staffPhoneMeta = const VerificationMeta(
    'staffPhone',
  );
  @override
  late final GeneratedColumn<String> staffPhone = GeneratedColumn<String>(
    'staff_phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _replacedByIdMeta = const VerificationMeta(
    'replacedById',
  );
  @override
  late final GeneratedColumn<int> replacedById = GeneratedColumn<int>(
    'replaced_by_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    staffId,
    role,
    capabilities,
    gateName,
    shiftStart,
    shiftEnd,
    instructions,
    responseStatus,
    declineReasonCode,
    declineNote,
    declinedAt,
    respondedAt,
    notifiedAt,
    seenAt,
    acceptedAt,
    staffName,
    staffPhone,
    replacedById,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'my_event_assignments';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEventAssignment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('staff_id')) {
      context.handle(
        _staffIdMeta,
        staffId.isAcceptableOrUnknown(data['staff_id']!, _staffIdMeta),
      );
    } else if (isInserting) {
      context.missing(_staffIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('capabilities')) {
      context.handle(
        _capabilitiesMeta,
        capabilities.isAcceptableOrUnknown(
          data['capabilities']!,
          _capabilitiesMeta,
        ),
      );
    }
    if (data.containsKey('gate_name')) {
      context.handle(
        _gateNameMeta,
        gateName.isAcceptableOrUnknown(data['gate_name']!, _gateNameMeta),
      );
    }
    if (data.containsKey('shift_start')) {
      context.handle(
        _shiftStartMeta,
        shiftStart.isAcceptableOrUnknown(data['shift_start']!, _shiftStartMeta),
      );
    }
    if (data.containsKey('shift_end')) {
      context.handle(
        _shiftEndMeta,
        shiftEnd.isAcceptableOrUnknown(data['shift_end']!, _shiftEndMeta),
      );
    }
    if (data.containsKey('instructions')) {
      context.handle(
        _instructionsMeta,
        instructions.isAcceptableOrUnknown(
          data['instructions']!,
          _instructionsMeta,
        ),
      );
    }
    if (data.containsKey('response_status')) {
      context.handle(
        _responseStatusMeta,
        responseStatus.isAcceptableOrUnknown(
          data['response_status']!,
          _responseStatusMeta,
        ),
      );
    }
    if (data.containsKey('decline_reason_code')) {
      context.handle(
        _declineReasonCodeMeta,
        declineReasonCode.isAcceptableOrUnknown(
          data['decline_reason_code']!,
          _declineReasonCodeMeta,
        ),
      );
    }
    if (data.containsKey('decline_note')) {
      context.handle(
        _declineNoteMeta,
        declineNote.isAcceptableOrUnknown(
          data['decline_note']!,
          _declineNoteMeta,
        ),
      );
    }
    if (data.containsKey('declined_at')) {
      context.handle(
        _declinedAtMeta,
        declinedAt.isAcceptableOrUnknown(data['declined_at']!, _declinedAtMeta),
      );
    }
    if (data.containsKey('responded_at')) {
      context.handle(
        _respondedAtMeta,
        respondedAt.isAcceptableOrUnknown(
          data['responded_at']!,
          _respondedAtMeta,
        ),
      );
    }
    if (data.containsKey('notified_at')) {
      context.handle(
        _notifiedAtMeta,
        notifiedAt.isAcceptableOrUnknown(data['notified_at']!, _notifiedAtMeta),
      );
    }
    if (data.containsKey('seen_at')) {
      context.handle(
        _seenAtMeta,
        seenAt.isAcceptableOrUnknown(data['seen_at']!, _seenAtMeta),
      );
    }
    if (data.containsKey('accepted_at')) {
      context.handle(
        _acceptedAtMeta,
        acceptedAt.isAcceptableOrUnknown(data['accepted_at']!, _acceptedAtMeta),
      );
    }
    if (data.containsKey('staff_name')) {
      context.handle(
        _staffNameMeta,
        staffName.isAcceptableOrUnknown(data['staff_name']!, _staffNameMeta),
      );
    }
    if (data.containsKey('staff_phone')) {
      context.handle(
        _staffPhoneMeta,
        staffPhone.isAcceptableOrUnknown(data['staff_phone']!, _staffPhoneMeta),
      );
    }
    if (data.containsKey('replaced_by_id')) {
      context.handle(
        _replacedByIdMeta,
        replacedById.isAcceptableOrUnknown(
          data['replaced_by_id']!,
          _replacedByIdMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalEventAssignment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEventAssignment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      staffId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}staff_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      capabilities: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capabilities'],
      )!,
      gateName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gate_name'],
      )!,
      shiftStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}shift_start'],
      ),
      shiftEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}shift_end'],
      ),
      instructions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instructions'],
      )!,
      responseStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}response_status'],
      )!,
      declineReasonCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decline_reason_code'],
      ),
      declineNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decline_note'],
      ),
      declinedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}declined_at'],
      ),
      respondedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}responded_at'],
      ),
      notifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}notified_at'],
      ),
      seenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}seen_at'],
      ),
      acceptedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}accepted_at'],
      ),
      staffName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}staff_name'],
      )!,
      staffPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}staff_phone'],
      )!,
      replacedById: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}replaced_by_id'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $MyEventAssignmentsTableTable createAlias(String alias) {
    return $MyEventAssignmentsTableTable(attachedDatabase, alias);
  }
}

class LocalEventAssignment extends DataClass
    implements Insertable<LocalEventAssignment> {
  final int id;
  final int eventId;
  final int staffId;
  final String role;
  final String capabilities;
  final String gateName;
  final DateTime? shiftStart;
  final DateTime? shiftEnd;
  final String instructions;
  final String responseStatus;
  final String? declineReasonCode;
  final String? declineNote;
  final DateTime? declinedAt;
  final DateTime? respondedAt;
  final DateTime? notifiedAt;
  final DateTime? seenAt;
  final DateTime? acceptedAt;
  final String staffName;
  final String staffPhone;
  final int? replacedById;
  final int version;
  final DateTime? updatedAt;
  const LocalEventAssignment({
    required this.id,
    required this.eventId,
    required this.staffId,
    required this.role,
    required this.capabilities,
    required this.gateName,
    this.shiftStart,
    this.shiftEnd,
    required this.instructions,
    required this.responseStatus,
    this.declineReasonCode,
    this.declineNote,
    this.declinedAt,
    this.respondedAt,
    this.notifiedAt,
    this.seenAt,
    this.acceptedAt,
    required this.staffName,
    required this.staffPhone,
    this.replacedById,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<int>(eventId);
    map['staff_id'] = Variable<int>(staffId);
    map['role'] = Variable<String>(role);
    map['capabilities'] = Variable<String>(capabilities);
    map['gate_name'] = Variable<String>(gateName);
    if (!nullToAbsent || shiftStart != null) {
      map['shift_start'] = Variable<DateTime>(shiftStart);
    }
    if (!nullToAbsent || shiftEnd != null) {
      map['shift_end'] = Variable<DateTime>(shiftEnd);
    }
    map['instructions'] = Variable<String>(instructions);
    map['response_status'] = Variable<String>(responseStatus);
    if (!nullToAbsent || declineReasonCode != null) {
      map['decline_reason_code'] = Variable<String>(declineReasonCode);
    }
    if (!nullToAbsent || declineNote != null) {
      map['decline_note'] = Variable<String>(declineNote);
    }
    if (!nullToAbsent || declinedAt != null) {
      map['declined_at'] = Variable<DateTime>(declinedAt);
    }
    if (!nullToAbsent || respondedAt != null) {
      map['responded_at'] = Variable<DateTime>(respondedAt);
    }
    if (!nullToAbsent || notifiedAt != null) {
      map['notified_at'] = Variable<DateTime>(notifiedAt);
    }
    if (!nullToAbsent || seenAt != null) {
      map['seen_at'] = Variable<DateTime>(seenAt);
    }
    if (!nullToAbsent || acceptedAt != null) {
      map['accepted_at'] = Variable<DateTime>(acceptedAt);
    }
    map['staff_name'] = Variable<String>(staffName);
    map['staff_phone'] = Variable<String>(staffPhone);
    if (!nullToAbsent || replacedById != null) {
      map['replaced_by_id'] = Variable<int>(replacedById);
    }
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  MyEventAssignmentsTableCompanion toCompanion(bool nullToAbsent) {
    return MyEventAssignmentsTableCompanion(
      id: Value(id),
      eventId: Value(eventId),
      staffId: Value(staffId),
      role: Value(role),
      capabilities: Value(capabilities),
      gateName: Value(gateName),
      shiftStart: shiftStart == null && nullToAbsent
          ? const Value.absent()
          : Value(shiftStart),
      shiftEnd: shiftEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(shiftEnd),
      instructions: Value(instructions),
      responseStatus: Value(responseStatus),
      declineReasonCode: declineReasonCode == null && nullToAbsent
          ? const Value.absent()
          : Value(declineReasonCode),
      declineNote: declineNote == null && nullToAbsent
          ? const Value.absent()
          : Value(declineNote),
      declinedAt: declinedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(declinedAt),
      respondedAt: respondedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(respondedAt),
      notifiedAt: notifiedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(notifiedAt),
      seenAt: seenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(seenAt),
      acceptedAt: acceptedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(acceptedAt),
      staffName: Value(staffName),
      staffPhone: Value(staffPhone),
      replacedById: replacedById == null && nullToAbsent
          ? const Value.absent()
          : Value(replacedById),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalEventAssignment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEventAssignment(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<int>(json['eventId']),
      staffId: serializer.fromJson<int>(json['staffId']),
      role: serializer.fromJson<String>(json['role']),
      capabilities: serializer.fromJson<String>(json['capabilities']),
      gateName: serializer.fromJson<String>(json['gateName']),
      shiftStart: serializer.fromJson<DateTime?>(json['shiftStart']),
      shiftEnd: serializer.fromJson<DateTime?>(json['shiftEnd']),
      instructions: serializer.fromJson<String>(json['instructions']),
      responseStatus: serializer.fromJson<String>(json['responseStatus']),
      declineReasonCode: serializer.fromJson<String?>(
        json['declineReasonCode'],
      ),
      declineNote: serializer.fromJson<String?>(json['declineNote']),
      declinedAt: serializer.fromJson<DateTime?>(json['declinedAt']),
      respondedAt: serializer.fromJson<DateTime?>(json['respondedAt']),
      notifiedAt: serializer.fromJson<DateTime?>(json['notifiedAt']),
      seenAt: serializer.fromJson<DateTime?>(json['seenAt']),
      acceptedAt: serializer.fromJson<DateTime?>(json['acceptedAt']),
      staffName: serializer.fromJson<String>(json['staffName']),
      staffPhone: serializer.fromJson<String>(json['staffPhone']),
      replacedById: serializer.fromJson<int?>(json['replacedById']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<int>(eventId),
      'staffId': serializer.toJson<int>(staffId),
      'role': serializer.toJson<String>(role),
      'capabilities': serializer.toJson<String>(capabilities),
      'gateName': serializer.toJson<String>(gateName),
      'shiftStart': serializer.toJson<DateTime?>(shiftStart),
      'shiftEnd': serializer.toJson<DateTime?>(shiftEnd),
      'instructions': serializer.toJson<String>(instructions),
      'responseStatus': serializer.toJson<String>(responseStatus),
      'declineReasonCode': serializer.toJson<String?>(declineReasonCode),
      'declineNote': serializer.toJson<String?>(declineNote),
      'declinedAt': serializer.toJson<DateTime?>(declinedAt),
      'respondedAt': serializer.toJson<DateTime?>(respondedAt),
      'notifiedAt': serializer.toJson<DateTime?>(notifiedAt),
      'seenAt': serializer.toJson<DateTime?>(seenAt),
      'acceptedAt': serializer.toJson<DateTime?>(acceptedAt),
      'staffName': serializer.toJson<String>(staffName),
      'staffPhone': serializer.toJson<String>(staffPhone),
      'replacedById': serializer.toJson<int?>(replacedById),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalEventAssignment copyWith({
    int? id,
    int? eventId,
    int? staffId,
    String? role,
    String? capabilities,
    String? gateName,
    Value<DateTime?> shiftStart = const Value.absent(),
    Value<DateTime?> shiftEnd = const Value.absent(),
    String? instructions,
    String? responseStatus,
    Value<String?> declineReasonCode = const Value.absent(),
    Value<String?> declineNote = const Value.absent(),
    Value<DateTime?> declinedAt = const Value.absent(),
    Value<DateTime?> respondedAt = const Value.absent(),
    Value<DateTime?> notifiedAt = const Value.absent(),
    Value<DateTime?> seenAt = const Value.absent(),
    Value<DateTime?> acceptedAt = const Value.absent(),
    String? staffName,
    String? staffPhone,
    Value<int?> replacedById = const Value.absent(),
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalEventAssignment(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    staffId: staffId ?? this.staffId,
    role: role ?? this.role,
    capabilities: capabilities ?? this.capabilities,
    gateName: gateName ?? this.gateName,
    shiftStart: shiftStart.present ? shiftStart.value : this.shiftStart,
    shiftEnd: shiftEnd.present ? shiftEnd.value : this.shiftEnd,
    instructions: instructions ?? this.instructions,
    responseStatus: responseStatus ?? this.responseStatus,
    declineReasonCode: declineReasonCode.present
        ? declineReasonCode.value
        : this.declineReasonCode,
    declineNote: declineNote.present ? declineNote.value : this.declineNote,
    declinedAt: declinedAt.present ? declinedAt.value : this.declinedAt,
    respondedAt: respondedAt.present ? respondedAt.value : this.respondedAt,
    notifiedAt: notifiedAt.present ? notifiedAt.value : this.notifiedAt,
    seenAt: seenAt.present ? seenAt.value : this.seenAt,
    acceptedAt: acceptedAt.present ? acceptedAt.value : this.acceptedAt,
    staffName: staffName ?? this.staffName,
    staffPhone: staffPhone ?? this.staffPhone,
    replacedById: replacedById.present ? replacedById.value : this.replacedById,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalEventAssignment copyWithCompanion(
    MyEventAssignmentsTableCompanion data,
  ) {
    return LocalEventAssignment(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      staffId: data.staffId.present ? data.staffId.value : this.staffId,
      role: data.role.present ? data.role.value : this.role,
      capabilities: data.capabilities.present
          ? data.capabilities.value
          : this.capabilities,
      gateName: data.gateName.present ? data.gateName.value : this.gateName,
      shiftStart: data.shiftStart.present
          ? data.shiftStart.value
          : this.shiftStart,
      shiftEnd: data.shiftEnd.present ? data.shiftEnd.value : this.shiftEnd,
      instructions: data.instructions.present
          ? data.instructions.value
          : this.instructions,
      responseStatus: data.responseStatus.present
          ? data.responseStatus.value
          : this.responseStatus,
      declineReasonCode: data.declineReasonCode.present
          ? data.declineReasonCode.value
          : this.declineReasonCode,
      declineNote: data.declineNote.present
          ? data.declineNote.value
          : this.declineNote,
      declinedAt: data.declinedAt.present
          ? data.declinedAt.value
          : this.declinedAt,
      respondedAt: data.respondedAt.present
          ? data.respondedAt.value
          : this.respondedAt,
      notifiedAt: data.notifiedAt.present
          ? data.notifiedAt.value
          : this.notifiedAt,
      seenAt: data.seenAt.present ? data.seenAt.value : this.seenAt,
      acceptedAt: data.acceptedAt.present
          ? data.acceptedAt.value
          : this.acceptedAt,
      staffName: data.staffName.present ? data.staffName.value : this.staffName,
      staffPhone: data.staffPhone.present
          ? data.staffPhone.value
          : this.staffPhone,
      replacedById: data.replacedById.present
          ? data.replacedById.value
          : this.replacedById,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEventAssignment(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('staffId: $staffId, ')
          ..write('role: $role, ')
          ..write('capabilities: $capabilities, ')
          ..write('gateName: $gateName, ')
          ..write('shiftStart: $shiftStart, ')
          ..write('shiftEnd: $shiftEnd, ')
          ..write('instructions: $instructions, ')
          ..write('responseStatus: $responseStatus, ')
          ..write('declineReasonCode: $declineReasonCode, ')
          ..write('declineNote: $declineNote, ')
          ..write('declinedAt: $declinedAt, ')
          ..write('respondedAt: $respondedAt, ')
          ..write('notifiedAt: $notifiedAt, ')
          ..write('seenAt: $seenAt, ')
          ..write('acceptedAt: $acceptedAt, ')
          ..write('staffName: $staffName, ')
          ..write('staffPhone: $staffPhone, ')
          ..write('replacedById: $replacedById, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    eventId,
    staffId,
    role,
    capabilities,
    gateName,
    shiftStart,
    shiftEnd,
    instructions,
    responseStatus,
    declineReasonCode,
    declineNote,
    declinedAt,
    respondedAt,
    notifiedAt,
    seenAt,
    acceptedAt,
    staffName,
    staffPhone,
    replacedById,
    version,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEventAssignment &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.staffId == this.staffId &&
          other.role == this.role &&
          other.capabilities == this.capabilities &&
          other.gateName == this.gateName &&
          other.shiftStart == this.shiftStart &&
          other.shiftEnd == this.shiftEnd &&
          other.instructions == this.instructions &&
          other.responseStatus == this.responseStatus &&
          other.declineReasonCode == this.declineReasonCode &&
          other.declineNote == this.declineNote &&
          other.declinedAt == this.declinedAt &&
          other.respondedAt == this.respondedAt &&
          other.notifiedAt == this.notifiedAt &&
          other.seenAt == this.seenAt &&
          other.acceptedAt == this.acceptedAt &&
          other.staffName == this.staffName &&
          other.staffPhone == this.staffPhone &&
          other.replacedById == this.replacedById &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class MyEventAssignmentsTableCompanion
    extends UpdateCompanion<LocalEventAssignment> {
  final Value<int> id;
  final Value<int> eventId;
  final Value<int> staffId;
  final Value<String> role;
  final Value<String> capabilities;
  final Value<String> gateName;
  final Value<DateTime?> shiftStart;
  final Value<DateTime?> shiftEnd;
  final Value<String> instructions;
  final Value<String> responseStatus;
  final Value<String?> declineReasonCode;
  final Value<String?> declineNote;
  final Value<DateTime?> declinedAt;
  final Value<DateTime?> respondedAt;
  final Value<DateTime?> notifiedAt;
  final Value<DateTime?> seenAt;
  final Value<DateTime?> acceptedAt;
  final Value<String> staffName;
  final Value<String> staffPhone;
  final Value<int?> replacedById;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const MyEventAssignmentsTableCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.staffId = const Value.absent(),
    this.role = const Value.absent(),
    this.capabilities = const Value.absent(),
    this.gateName = const Value.absent(),
    this.shiftStart = const Value.absent(),
    this.shiftEnd = const Value.absent(),
    this.instructions = const Value.absent(),
    this.responseStatus = const Value.absent(),
    this.declineReasonCode = const Value.absent(),
    this.declineNote = const Value.absent(),
    this.declinedAt = const Value.absent(),
    this.respondedAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.acceptedAt = const Value.absent(),
    this.staffName = const Value.absent(),
    this.staffPhone = const Value.absent(),
    this.replacedById = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  MyEventAssignmentsTableCompanion.insert({
    this.id = const Value.absent(),
    required int eventId,
    required int staffId,
    required String role,
    this.capabilities = const Value.absent(),
    this.gateName = const Value.absent(),
    this.shiftStart = const Value.absent(),
    this.shiftEnd = const Value.absent(),
    this.instructions = const Value.absent(),
    this.responseStatus = const Value.absent(),
    this.declineReasonCode = const Value.absent(),
    this.declineNote = const Value.absent(),
    this.declinedAt = const Value.absent(),
    this.respondedAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.acceptedAt = const Value.absent(),
    this.staffName = const Value.absent(),
    this.staffPhone = const Value.absent(),
    this.replacedById = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : eventId = Value(eventId),
       staffId = Value(staffId),
       role = Value(role);
  static Insertable<LocalEventAssignment> custom({
    Expression<int>? id,
    Expression<int>? eventId,
    Expression<int>? staffId,
    Expression<String>? role,
    Expression<String>? capabilities,
    Expression<String>? gateName,
    Expression<DateTime>? shiftStart,
    Expression<DateTime>? shiftEnd,
    Expression<String>? instructions,
    Expression<String>? responseStatus,
    Expression<String>? declineReasonCode,
    Expression<String>? declineNote,
    Expression<DateTime>? declinedAt,
    Expression<DateTime>? respondedAt,
    Expression<DateTime>? notifiedAt,
    Expression<DateTime>? seenAt,
    Expression<DateTime>? acceptedAt,
    Expression<String>? staffName,
    Expression<String>? staffPhone,
    Expression<int>? replacedById,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (staffId != null) 'staff_id': staffId,
      if (role != null) 'role': role,
      if (capabilities != null) 'capabilities': capabilities,
      if (gateName != null) 'gate_name': gateName,
      if (shiftStart != null) 'shift_start': shiftStart,
      if (shiftEnd != null) 'shift_end': shiftEnd,
      if (instructions != null) 'instructions': instructions,
      if (responseStatus != null) 'response_status': responseStatus,
      if (declineReasonCode != null) 'decline_reason_code': declineReasonCode,
      if (declineNote != null) 'decline_note': declineNote,
      if (declinedAt != null) 'declined_at': declinedAt,
      if (respondedAt != null) 'responded_at': respondedAt,
      if (notifiedAt != null) 'notified_at': notifiedAt,
      if (seenAt != null) 'seen_at': seenAt,
      if (acceptedAt != null) 'accepted_at': acceptedAt,
      if (staffName != null) 'staff_name': staffName,
      if (staffPhone != null) 'staff_phone': staffPhone,
      if (replacedById != null) 'replaced_by_id': replacedById,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  MyEventAssignmentsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? eventId,
    Value<int>? staffId,
    Value<String>? role,
    Value<String>? capabilities,
    Value<String>? gateName,
    Value<DateTime?>? shiftStart,
    Value<DateTime?>? shiftEnd,
    Value<String>? instructions,
    Value<String>? responseStatus,
    Value<String?>? declineReasonCode,
    Value<String?>? declineNote,
    Value<DateTime?>? declinedAt,
    Value<DateTime?>? respondedAt,
    Value<DateTime?>? notifiedAt,
    Value<DateTime?>? seenAt,
    Value<DateTime?>? acceptedAt,
    Value<String>? staffName,
    Value<String>? staffPhone,
    Value<int?>? replacedById,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return MyEventAssignmentsTableCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      staffId: staffId ?? this.staffId,
      role: role ?? this.role,
      capabilities: capabilities ?? this.capabilities,
      gateName: gateName ?? this.gateName,
      shiftStart: shiftStart ?? this.shiftStart,
      shiftEnd: shiftEnd ?? this.shiftEnd,
      instructions: instructions ?? this.instructions,
      responseStatus: responseStatus ?? this.responseStatus,
      declineReasonCode: declineReasonCode ?? this.declineReasonCode,
      declineNote: declineNote ?? this.declineNote,
      declinedAt: declinedAt ?? this.declinedAt,
      respondedAt: respondedAt ?? this.respondedAt,
      notifiedAt: notifiedAt ?? this.notifiedAt,
      seenAt: seenAt ?? this.seenAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      staffName: staffName ?? this.staffName,
      staffPhone: staffPhone ?? this.staffPhone,
      replacedById: replacedById ?? this.replacedById,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (staffId.present) {
      map['staff_id'] = Variable<int>(staffId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (capabilities.present) {
      map['capabilities'] = Variable<String>(capabilities.value);
    }
    if (gateName.present) {
      map['gate_name'] = Variable<String>(gateName.value);
    }
    if (shiftStart.present) {
      map['shift_start'] = Variable<DateTime>(shiftStart.value);
    }
    if (shiftEnd.present) {
      map['shift_end'] = Variable<DateTime>(shiftEnd.value);
    }
    if (instructions.present) {
      map['instructions'] = Variable<String>(instructions.value);
    }
    if (responseStatus.present) {
      map['response_status'] = Variable<String>(responseStatus.value);
    }
    if (declineReasonCode.present) {
      map['decline_reason_code'] = Variable<String>(declineReasonCode.value);
    }
    if (declineNote.present) {
      map['decline_note'] = Variable<String>(declineNote.value);
    }
    if (declinedAt.present) {
      map['declined_at'] = Variable<DateTime>(declinedAt.value);
    }
    if (respondedAt.present) {
      map['responded_at'] = Variable<DateTime>(respondedAt.value);
    }
    if (notifiedAt.present) {
      map['notified_at'] = Variable<DateTime>(notifiedAt.value);
    }
    if (seenAt.present) {
      map['seen_at'] = Variable<DateTime>(seenAt.value);
    }
    if (acceptedAt.present) {
      map['accepted_at'] = Variable<DateTime>(acceptedAt.value);
    }
    if (staffName.present) {
      map['staff_name'] = Variable<String>(staffName.value);
    }
    if (staffPhone.present) {
      map['staff_phone'] = Variable<String>(staffPhone.value);
    }
    if (replacedById.present) {
      map['replaced_by_id'] = Variable<int>(replacedById.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MyEventAssignmentsTableCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('staffId: $staffId, ')
          ..write('role: $role, ')
          ..write('capabilities: $capabilities, ')
          ..write('gateName: $gateName, ')
          ..write('shiftStart: $shiftStart, ')
          ..write('shiftEnd: $shiftEnd, ')
          ..write('instructions: $instructions, ')
          ..write('responseStatus: $responseStatus, ')
          ..write('declineReasonCode: $declineReasonCode, ')
          ..write('declineNote: $declineNote, ')
          ..write('declinedAt: $declinedAt, ')
          ..write('respondedAt: $respondedAt, ')
          ..write('notifiedAt: $notifiedAt, ')
          ..write('seenAt: $seenAt, ')
          ..write('acceptedAt: $acceptedAt, ')
          ..write('staffName: $staffName, ')
          ..write('staffPhone: $staffPhone, ')
          ..write('replacedById: $replacedById, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $EventHostsTableTable extends EventHostsTable
    with TableInfo<$EventHostsTableTable, LocalEventHost> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventHostsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    name,
    phone,
    notes,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'event_hosts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEventHost> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalEventHost map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEventHost(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $EventHostsTableTable createAlias(String alias) {
    return $EventHostsTableTable(attachedDatabase, alias);
  }
}

class LocalEventHost extends DataClass implements Insertable<LocalEventHost> {
  final int id;
  final int eventId;
  final String name;
  final String phone;
  final String notes;
  final int version;
  final DateTime? updatedAt;
  const LocalEventHost({
    required this.id,
    required this.eventId,
    required this.name,
    required this.phone,
    required this.notes,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<int>(eventId);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    map['notes'] = Variable<String>(notes);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  EventHostsTableCompanion toCompanion(bool nullToAbsent) {
    return EventHostsTableCompanion(
      id: Value(id),
      eventId: Value(eventId),
      name: Value(name),
      phone: Value(phone),
      notes: Value(notes),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalEventHost.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEventHost(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<int>(json['eventId']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      notes: serializer.fromJson<String>(json['notes']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<int>(eventId),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'notes': serializer.toJson<String>(notes),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalEventHost copyWith({
    int? id,
    int? eventId,
    String? name,
    String? phone,
    String? notes,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalEventHost(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    notes: notes ?? this.notes,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalEventHost copyWithCompanion(EventHostsTableCompanion data) {
    return LocalEventHost(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      notes: data.notes.present ? data.notes.value : this.notes,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEventHost(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('notes: $notes, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, eventId, name, phone, notes, version, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEventHost &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.notes == this.notes &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class EventHostsTableCompanion extends UpdateCompanion<LocalEventHost> {
  final Value<int> id;
  final Value<int> eventId;
  final Value<String> name;
  final Value<String> phone;
  final Value<String> notes;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const EventHostsTableCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.notes = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EventHostsTableCompanion.insert({
    this.id = const Value.absent(),
    required int eventId,
    required String name,
    this.phone = const Value.absent(),
    this.notes = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : eventId = Value(eventId),
       name = Value(name);
  static Insertable<LocalEventHost> custom({
    Expression<int>? id,
    Expression<int>? eventId,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? notes,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (notes != null) 'notes': notes,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EventHostsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? eventId,
    Value<String>? name,
    Value<String>? phone,
    Value<String>? notes,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return EventHostsTableCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventHostsTableCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('notes: $notes, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $EventPassesTableTable extends EventPassesTable
    with TableInfo<$EventPassesTableTable, LocalEventPass> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventPassesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<int> hostId = GeneratedColumn<int>(
    'host_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tokenMeta = const VerificationMeta('token');
  @override
  late final GeneratedColumn<String> token = GeneratedColumn<String>(
    'token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousTokenMeta = const VerificationMeta(
    'previousToken',
  );
  @override
  late final GeneratedColumn<String> previousToken = GeneratedColumn<String>(
    'previous_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _quotaMeta = const VerificationMeta('quota');
  @override
  late final GeneratedColumn<int> quota = GeneratedColumn<int>(
    'quota',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  @override
  late final GeneratedColumn<DateTime> validFrom = GeneratedColumn<DateTime>(
    'valid_from',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validUntilMeta = const VerificationMeta(
    'validUntil',
  );
  @override
  late final GeneratedColumn<DateTime> validUntil = GeneratedColumn<DateTime>(
    'valid_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revokedAtMeta = const VerificationMeta(
    'revokedAt',
  );
  @override
  late final GeneratedColumn<DateTime> revokedAt = GeneratedColumn<DateTime>(
    'revoked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _enteredCountMeta = const VerificationMeta(
    'enteredCount',
  );
  @override
  late final GeneratedColumn<int> enteredCount = GeneratedColumn<int>(
    'entered_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _cardSentAtMeta = const VerificationMeta(
    'cardSentAt',
  );
  @override
  late final GeneratedColumn<DateTime> cardSentAt = GeneratedColumn<DateTime>(
    'card_sent_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    hostId,
    token,
    previousToken,
    label,
    quota,
    validFrom,
    validUntil,
    revokedAt,
    enteredCount,
    cardSentAt,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'event_passes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEventPass> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    }
    if (data.containsKey('token')) {
      context.handle(
        _tokenMeta,
        token.isAcceptableOrUnknown(data['token']!, _tokenMeta),
      );
    } else if (isInserting) {
      context.missing(_tokenMeta);
    }
    if (data.containsKey('previous_token')) {
      context.handle(
        _previousTokenMeta,
        previousToken.isAcceptableOrUnknown(
          data['previous_token']!,
          _previousTokenMeta,
        ),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('quota')) {
      context.handle(
        _quotaMeta,
        quota.isAcceptableOrUnknown(data['quota']!, _quotaMeta),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    }
    if (data.containsKey('valid_until')) {
      context.handle(
        _validUntilMeta,
        validUntil.isAcceptableOrUnknown(data['valid_until']!, _validUntilMeta),
      );
    }
    if (data.containsKey('revoked_at')) {
      context.handle(
        _revokedAtMeta,
        revokedAt.isAcceptableOrUnknown(data['revoked_at']!, _revokedAtMeta),
      );
    }
    if (data.containsKey('entered_count')) {
      context.handle(
        _enteredCountMeta,
        enteredCount.isAcceptableOrUnknown(
          data['entered_count']!,
          _enteredCountMeta,
        ),
      );
    }
    if (data.containsKey('card_sent_at')) {
      context.handle(
        _cardSentAtMeta,
        cardSentAt.isAcceptableOrUnknown(
          data['card_sent_at']!,
          _cardSentAtMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalEventPass map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEventPass(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}host_id'],
      ),
      token: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}token'],
      )!,
      previousToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_token'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      quota: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quota'],
      ),
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}valid_from'],
      ),
      validUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}valid_until'],
      ),
      revokedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}revoked_at'],
      ),
      enteredCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entered_count'],
      )!,
      cardSentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}card_sent_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $EventPassesTableTable createAlias(String alias) {
    return $EventPassesTableTable(attachedDatabase, alias);
  }
}

class LocalEventPass extends DataClass implements Insertable<LocalEventPass> {
  final int id;
  final int eventId;
  final int? hostId;
  final String token;
  final String? previousToken;
  final String label;
  final int? quota;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final DateTime? revokedAt;
  final int enteredCount;
  final DateTime? cardSentAt;
  final int version;
  final DateTime? updatedAt;
  const LocalEventPass({
    required this.id,
    required this.eventId,
    this.hostId,
    required this.token,
    this.previousToken,
    required this.label,
    this.quota,
    this.validFrom,
    this.validUntil,
    this.revokedAt,
    required this.enteredCount,
    this.cardSentAt,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<int>(eventId);
    if (!nullToAbsent || hostId != null) {
      map['host_id'] = Variable<int>(hostId);
    }
    map['token'] = Variable<String>(token);
    if (!nullToAbsent || previousToken != null) {
      map['previous_token'] = Variable<String>(previousToken);
    }
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || quota != null) {
      map['quota'] = Variable<int>(quota);
    }
    if (!nullToAbsent || validFrom != null) {
      map['valid_from'] = Variable<DateTime>(validFrom);
    }
    if (!nullToAbsent || validUntil != null) {
      map['valid_until'] = Variable<DateTime>(validUntil);
    }
    if (!nullToAbsent || revokedAt != null) {
      map['revoked_at'] = Variable<DateTime>(revokedAt);
    }
    map['entered_count'] = Variable<int>(enteredCount);
    if (!nullToAbsent || cardSentAt != null) {
      map['card_sent_at'] = Variable<DateTime>(cardSentAt);
    }
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  EventPassesTableCompanion toCompanion(bool nullToAbsent) {
    return EventPassesTableCompanion(
      id: Value(id),
      eventId: Value(eventId),
      hostId: hostId == null && nullToAbsent
          ? const Value.absent()
          : Value(hostId),
      token: Value(token),
      previousToken: previousToken == null && nullToAbsent
          ? const Value.absent()
          : Value(previousToken),
      label: Value(label),
      quota: quota == null && nullToAbsent
          ? const Value.absent()
          : Value(quota),
      validFrom: validFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(validFrom),
      validUntil: validUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(validUntil),
      revokedAt: revokedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(revokedAt),
      enteredCount: Value(enteredCount),
      cardSentAt: cardSentAt == null && nullToAbsent
          ? const Value.absent()
          : Value(cardSentAt),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalEventPass.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEventPass(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<int>(json['eventId']),
      hostId: serializer.fromJson<int?>(json['hostId']),
      token: serializer.fromJson<String>(json['token']),
      previousToken: serializer.fromJson<String?>(json['previousToken']),
      label: serializer.fromJson<String>(json['label']),
      quota: serializer.fromJson<int?>(json['quota']),
      validFrom: serializer.fromJson<DateTime?>(json['validFrom']),
      validUntil: serializer.fromJson<DateTime?>(json['validUntil']),
      revokedAt: serializer.fromJson<DateTime?>(json['revokedAt']),
      enteredCount: serializer.fromJson<int>(json['enteredCount']),
      cardSentAt: serializer.fromJson<DateTime?>(json['cardSentAt']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<int>(eventId),
      'hostId': serializer.toJson<int?>(hostId),
      'token': serializer.toJson<String>(token),
      'previousToken': serializer.toJson<String?>(previousToken),
      'label': serializer.toJson<String>(label),
      'quota': serializer.toJson<int?>(quota),
      'validFrom': serializer.toJson<DateTime?>(validFrom),
      'validUntil': serializer.toJson<DateTime?>(validUntil),
      'revokedAt': serializer.toJson<DateTime?>(revokedAt),
      'enteredCount': serializer.toJson<int>(enteredCount),
      'cardSentAt': serializer.toJson<DateTime?>(cardSentAt),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalEventPass copyWith({
    int? id,
    int? eventId,
    Value<int?> hostId = const Value.absent(),
    String? token,
    Value<String?> previousToken = const Value.absent(),
    String? label,
    Value<int?> quota = const Value.absent(),
    Value<DateTime?> validFrom = const Value.absent(),
    Value<DateTime?> validUntil = const Value.absent(),
    Value<DateTime?> revokedAt = const Value.absent(),
    int? enteredCount,
    Value<DateTime?> cardSentAt = const Value.absent(),
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalEventPass(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    hostId: hostId.present ? hostId.value : this.hostId,
    token: token ?? this.token,
    previousToken: previousToken.present
        ? previousToken.value
        : this.previousToken,
    label: label ?? this.label,
    quota: quota.present ? quota.value : this.quota,
    validFrom: validFrom.present ? validFrom.value : this.validFrom,
    validUntil: validUntil.present ? validUntil.value : this.validUntil,
    revokedAt: revokedAt.present ? revokedAt.value : this.revokedAt,
    enteredCount: enteredCount ?? this.enteredCount,
    cardSentAt: cardSentAt.present ? cardSentAt.value : this.cardSentAt,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalEventPass copyWithCompanion(EventPassesTableCompanion data) {
    return LocalEventPass(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      token: data.token.present ? data.token.value : this.token,
      previousToken: data.previousToken.present
          ? data.previousToken.value
          : this.previousToken,
      label: data.label.present ? data.label.value : this.label,
      quota: data.quota.present ? data.quota.value : this.quota,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validUntil: data.validUntil.present
          ? data.validUntil.value
          : this.validUntil,
      revokedAt: data.revokedAt.present ? data.revokedAt.value : this.revokedAt,
      enteredCount: data.enteredCount.present
          ? data.enteredCount.value
          : this.enteredCount,
      cardSentAt: data.cardSentAt.present
          ? data.cardSentAt.value
          : this.cardSentAt,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEventPass(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('hostId: $hostId, ')
          ..write('token: $token, ')
          ..write('previousToken: $previousToken, ')
          ..write('label: $label, ')
          ..write('quota: $quota, ')
          ..write('validFrom: $validFrom, ')
          ..write('validUntil: $validUntil, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('enteredCount: $enteredCount, ')
          ..write('cardSentAt: $cardSentAt, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    eventId,
    hostId,
    token,
    previousToken,
    label,
    quota,
    validFrom,
    validUntil,
    revokedAt,
    enteredCount,
    cardSentAt,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEventPass &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.hostId == this.hostId &&
          other.token == this.token &&
          other.previousToken == this.previousToken &&
          other.label == this.label &&
          other.quota == this.quota &&
          other.validFrom == this.validFrom &&
          other.validUntil == this.validUntil &&
          other.revokedAt == this.revokedAt &&
          other.enteredCount == this.enteredCount &&
          other.cardSentAt == this.cardSentAt &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class EventPassesTableCompanion extends UpdateCompanion<LocalEventPass> {
  final Value<int> id;
  final Value<int> eventId;
  final Value<int?> hostId;
  final Value<String> token;
  final Value<String?> previousToken;
  final Value<String> label;
  final Value<int?> quota;
  final Value<DateTime?> validFrom;
  final Value<DateTime?> validUntil;
  final Value<DateTime?> revokedAt;
  final Value<int> enteredCount;
  final Value<DateTime?> cardSentAt;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const EventPassesTableCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.hostId = const Value.absent(),
    this.token = const Value.absent(),
    this.previousToken = const Value.absent(),
    this.label = const Value.absent(),
    this.quota = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validUntil = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.enteredCount = const Value.absent(),
    this.cardSentAt = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EventPassesTableCompanion.insert({
    this.id = const Value.absent(),
    required int eventId,
    this.hostId = const Value.absent(),
    required String token,
    this.previousToken = const Value.absent(),
    this.label = const Value.absent(),
    this.quota = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validUntil = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.enteredCount = const Value.absent(),
    this.cardSentAt = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : eventId = Value(eventId),
       token = Value(token);
  static Insertable<LocalEventPass> custom({
    Expression<int>? id,
    Expression<int>? eventId,
    Expression<int>? hostId,
    Expression<String>? token,
    Expression<String>? previousToken,
    Expression<String>? label,
    Expression<int>? quota,
    Expression<DateTime>? validFrom,
    Expression<DateTime>? validUntil,
    Expression<DateTime>? revokedAt,
    Expression<int>? enteredCount,
    Expression<DateTime>? cardSentAt,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (hostId != null) 'host_id': hostId,
      if (token != null) 'token': token,
      if (previousToken != null) 'previous_token': previousToken,
      if (label != null) 'label': label,
      if (quota != null) 'quota': quota,
      if (validFrom != null) 'valid_from': validFrom,
      if (validUntil != null) 'valid_until': validUntil,
      if (revokedAt != null) 'revoked_at': revokedAt,
      if (enteredCount != null) 'entered_count': enteredCount,
      if (cardSentAt != null) 'card_sent_at': cardSentAt,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EventPassesTableCompanion copyWith({
    Value<int>? id,
    Value<int>? eventId,
    Value<int?>? hostId,
    Value<String>? token,
    Value<String?>? previousToken,
    Value<String>? label,
    Value<int?>? quota,
    Value<DateTime?>? validFrom,
    Value<DateTime?>? validUntil,
    Value<DateTime?>? revokedAt,
    Value<int>? enteredCount,
    Value<DateTime?>? cardSentAt,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return EventPassesTableCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      hostId: hostId ?? this.hostId,
      token: token ?? this.token,
      previousToken: previousToken ?? this.previousToken,
      label: label ?? this.label,
      quota: quota ?? this.quota,
      validFrom: validFrom ?? this.validFrom,
      validUntil: validUntil ?? this.validUntil,
      revokedAt: revokedAt ?? this.revokedAt,
      enteredCount: enteredCount ?? this.enteredCount,
      cardSentAt: cardSentAt ?? this.cardSentAt,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<int>(hostId.value);
    }
    if (token.present) {
      map['token'] = Variable<String>(token.value);
    }
    if (previousToken.present) {
      map['previous_token'] = Variable<String>(previousToken.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (quota.present) {
      map['quota'] = Variable<int>(quota.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<DateTime>(validFrom.value);
    }
    if (validUntil.present) {
      map['valid_until'] = Variable<DateTime>(validUntil.value);
    }
    if (revokedAt.present) {
      map['revoked_at'] = Variable<DateTime>(revokedAt.value);
    }
    if (enteredCount.present) {
      map['entered_count'] = Variable<int>(enteredCount.value);
    }
    if (cardSentAt.present) {
      map['card_sent_at'] = Variable<DateTime>(cardSentAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventPassesTableCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('hostId: $hostId, ')
          ..write('token: $token, ')
          ..write('previousToken: $previousToken, ')
          ..write('label: $label, ')
          ..write('quota: $quota, ')
          ..write('validFrom: $validFrom, ')
          ..write('validUntil: $validUntil, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('enteredCount: $enteredCount, ')
          ..write('cardSentAt: $cardSentAt, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $CheckInLogsTableTable extends CheckInLogsTable
    with TableInfo<$CheckInLogsTableTable, LocalCheckInLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckInLogsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _guestIdMeta = const VerificationMeta(
    'guestId',
  );
  @override
  late final GeneratedColumn<int> guestId = GeneratedColumn<int>(
    'guest_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _guestNameMeta = const VerificationMeta(
    'guestName',
  );
  @override
  late final GeneratedColumn<String> guestName = GeneratedColumn<String>(
    'guest_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _passIdMeta = const VerificationMeta('passId');
  @override
  late final GeneratedColumn<int> passId = GeneratedColumn<int>(
    'pass_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _partySizeMeta = const VerificationMeta(
    'partySize',
  );
  @override
  late final GeneratedColumn<int> partySize = GeneratedColumn<int>(
    'party_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('scan'),
  );
  static const VerificationMeta _staffIdMeta = const VerificationMeta(
    'staffId',
  );
  @override
  late final GeneratedColumn<int> staffId = GeneratedColumn<int>(
    'staff_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _staffNameMeta = const VerificationMeta(
    'staffName',
  );
  @override
  late final GeneratedColumn<String> staffName = GeneratedColumn<String>(
    'staff_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _companionsCountMeta = const VerificationMeta(
    'companionsCount',
  );
  @override
  late final GeneratedColumn<int> companionsCount = GeneratedColumn<int>(
    'companions_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _scannedAtMeta = const VerificationMeta(
    'scannedAt',
  );
  @override
  late final GeneratedColumn<DateTime> scannedAt = GeneratedColumn<DateTime>(
    'scanned_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gateNameMeta = const VerificationMeta(
    'gateName',
  );
  @override
  late final GeneratedColumn<String> gateName = GeneratedColumn<String>(
    'gate_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    guestId,
    guestName,
    passId,
    partySize,
    source,
    staffId,
    staffName,
    companionsCount,
    idempotencyKey,
    scannedAt,
    gateName,
    timestamp,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkin_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCheckInLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('guest_id')) {
      context.handle(
        _guestIdMeta,
        guestId.isAcceptableOrUnknown(data['guest_id']!, _guestIdMeta),
      );
    }
    if (data.containsKey('guest_name')) {
      context.handle(
        _guestNameMeta,
        guestName.isAcceptableOrUnknown(data['guest_name']!, _guestNameMeta),
      );
    }
    if (data.containsKey('pass_id')) {
      context.handle(
        _passIdMeta,
        passId.isAcceptableOrUnknown(data['pass_id']!, _passIdMeta),
      );
    }
    if (data.containsKey('party_size')) {
      context.handle(
        _partySizeMeta,
        partySize.isAcceptableOrUnknown(data['party_size']!, _partySizeMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('staff_id')) {
      context.handle(
        _staffIdMeta,
        staffId.isAcceptableOrUnknown(data['staff_id']!, _staffIdMeta),
      );
    }
    if (data.containsKey('staff_name')) {
      context.handle(
        _staffNameMeta,
        staffName.isAcceptableOrUnknown(data['staff_name']!, _staffNameMeta),
      );
    }
    if (data.containsKey('companions_count')) {
      context.handle(
        _companionsCountMeta,
        companionsCount.isAcceptableOrUnknown(
          data['companions_count']!,
          _companionsCountMeta,
        ),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    }
    if (data.containsKey('scanned_at')) {
      context.handle(
        _scannedAtMeta,
        scannedAt.isAcceptableOrUnknown(data['scanned_at']!, _scannedAtMeta),
      );
    }
    if (data.containsKey('gate_name')) {
      context.handle(
        _gateNameMeta,
        gateName.isAcceptableOrUnknown(data['gate_name']!, _gateNameMeta),
      );
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCheckInLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCheckInLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      guestId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}guest_id'],
      ),
      guestName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guest_name'],
      )!,
      passId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pass_id'],
      ),
      partySize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}party_size'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      staffId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}staff_id'],
      ),
      staffName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}staff_name'],
      )!,
      companionsCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}companions_count'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      scannedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scanned_at'],
      ),
      gateName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gate_name'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
    );
  }

  @override
  $CheckInLogsTableTable createAlias(String alias) {
    return $CheckInLogsTableTable(attachedDatabase, alias);
  }
}

class LocalCheckInLog extends DataClass implements Insertable<LocalCheckInLog> {
  final int id;
  final int? guestId;
  final String guestName;
  final int? passId;
  final int partySize;
  final String source;
  final int? staffId;
  final String staffName;
  final int companionsCount;
  final String idempotencyKey;
  final DateTime? scannedAt;
  final String gateName;
  final DateTime timestamp;
  const LocalCheckInLog({
    required this.id,
    this.guestId,
    required this.guestName,
    this.passId,
    required this.partySize,
    required this.source,
    this.staffId,
    required this.staffName,
    required this.companionsCount,
    required this.idempotencyKey,
    this.scannedAt,
    required this.gateName,
    required this.timestamp,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || guestId != null) {
      map['guest_id'] = Variable<int>(guestId);
    }
    map['guest_name'] = Variable<String>(guestName);
    if (!nullToAbsent || passId != null) {
      map['pass_id'] = Variable<int>(passId);
    }
    map['party_size'] = Variable<int>(partySize);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || staffId != null) {
      map['staff_id'] = Variable<int>(staffId);
    }
    map['staff_name'] = Variable<String>(staffName);
    map['companions_count'] = Variable<int>(companionsCount);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    if (!nullToAbsent || scannedAt != null) {
      map['scanned_at'] = Variable<DateTime>(scannedAt);
    }
    map['gate_name'] = Variable<String>(gateName);
    map['timestamp'] = Variable<DateTime>(timestamp);
    return map;
  }

  CheckInLogsTableCompanion toCompanion(bool nullToAbsent) {
    return CheckInLogsTableCompanion(
      id: Value(id),
      guestId: guestId == null && nullToAbsent
          ? const Value.absent()
          : Value(guestId),
      guestName: Value(guestName),
      passId: passId == null && nullToAbsent
          ? const Value.absent()
          : Value(passId),
      partySize: Value(partySize),
      source: Value(source),
      staffId: staffId == null && nullToAbsent
          ? const Value.absent()
          : Value(staffId),
      staffName: Value(staffName),
      companionsCount: Value(companionsCount),
      idempotencyKey: Value(idempotencyKey),
      scannedAt: scannedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(scannedAt),
      gateName: Value(gateName),
      timestamp: Value(timestamp),
    );
  }

  factory LocalCheckInLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCheckInLog(
      id: serializer.fromJson<int>(json['id']),
      guestId: serializer.fromJson<int?>(json['guestId']),
      guestName: serializer.fromJson<String>(json['guestName']),
      passId: serializer.fromJson<int?>(json['passId']),
      partySize: serializer.fromJson<int>(json['partySize']),
      source: serializer.fromJson<String>(json['source']),
      staffId: serializer.fromJson<int?>(json['staffId']),
      staffName: serializer.fromJson<String>(json['staffName']),
      companionsCount: serializer.fromJson<int>(json['companionsCount']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      scannedAt: serializer.fromJson<DateTime?>(json['scannedAt']),
      gateName: serializer.fromJson<String>(json['gateName']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'guestId': serializer.toJson<int?>(guestId),
      'guestName': serializer.toJson<String>(guestName),
      'passId': serializer.toJson<int?>(passId),
      'partySize': serializer.toJson<int>(partySize),
      'source': serializer.toJson<String>(source),
      'staffId': serializer.toJson<int?>(staffId),
      'staffName': serializer.toJson<String>(staffName),
      'companionsCount': serializer.toJson<int>(companionsCount),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'scannedAt': serializer.toJson<DateTime?>(scannedAt),
      'gateName': serializer.toJson<String>(gateName),
      'timestamp': serializer.toJson<DateTime>(timestamp),
    };
  }

  LocalCheckInLog copyWith({
    int? id,
    Value<int?> guestId = const Value.absent(),
    String? guestName,
    Value<int?> passId = const Value.absent(),
    int? partySize,
    String? source,
    Value<int?> staffId = const Value.absent(),
    String? staffName,
    int? companionsCount,
    String? idempotencyKey,
    Value<DateTime?> scannedAt = const Value.absent(),
    String? gateName,
    DateTime? timestamp,
  }) => LocalCheckInLog(
    id: id ?? this.id,
    guestId: guestId.present ? guestId.value : this.guestId,
    guestName: guestName ?? this.guestName,
    passId: passId.present ? passId.value : this.passId,
    partySize: partySize ?? this.partySize,
    source: source ?? this.source,
    staffId: staffId.present ? staffId.value : this.staffId,
    staffName: staffName ?? this.staffName,
    companionsCount: companionsCount ?? this.companionsCount,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    scannedAt: scannedAt.present ? scannedAt.value : this.scannedAt,
    gateName: gateName ?? this.gateName,
    timestamp: timestamp ?? this.timestamp,
  );
  LocalCheckInLog copyWithCompanion(CheckInLogsTableCompanion data) {
    return LocalCheckInLog(
      id: data.id.present ? data.id.value : this.id,
      guestId: data.guestId.present ? data.guestId.value : this.guestId,
      guestName: data.guestName.present ? data.guestName.value : this.guestName,
      passId: data.passId.present ? data.passId.value : this.passId,
      partySize: data.partySize.present ? data.partySize.value : this.partySize,
      source: data.source.present ? data.source.value : this.source,
      staffId: data.staffId.present ? data.staffId.value : this.staffId,
      staffName: data.staffName.present ? data.staffName.value : this.staffName,
      companionsCount: data.companionsCount.present
          ? data.companionsCount.value
          : this.companionsCount,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      scannedAt: data.scannedAt.present ? data.scannedAt.value : this.scannedAt,
      gateName: data.gateName.present ? data.gateName.value : this.gateName,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCheckInLog(')
          ..write('id: $id, ')
          ..write('guestId: $guestId, ')
          ..write('guestName: $guestName, ')
          ..write('passId: $passId, ')
          ..write('partySize: $partySize, ')
          ..write('source: $source, ')
          ..write('staffId: $staffId, ')
          ..write('staffName: $staffName, ')
          ..write('companionsCount: $companionsCount, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('gateName: $gateName, ')
          ..write('timestamp: $timestamp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    guestId,
    guestName,
    passId,
    partySize,
    source,
    staffId,
    staffName,
    companionsCount,
    idempotencyKey,
    scannedAt,
    gateName,
    timestamp,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCheckInLog &&
          other.id == this.id &&
          other.guestId == this.guestId &&
          other.guestName == this.guestName &&
          other.passId == this.passId &&
          other.partySize == this.partySize &&
          other.source == this.source &&
          other.staffId == this.staffId &&
          other.staffName == this.staffName &&
          other.companionsCount == this.companionsCount &&
          other.idempotencyKey == this.idempotencyKey &&
          other.scannedAt == this.scannedAt &&
          other.gateName == this.gateName &&
          other.timestamp == this.timestamp);
}

class CheckInLogsTableCompanion extends UpdateCompanion<LocalCheckInLog> {
  final Value<int> id;
  final Value<int?> guestId;
  final Value<String> guestName;
  final Value<int?> passId;
  final Value<int> partySize;
  final Value<String> source;
  final Value<int?> staffId;
  final Value<String> staffName;
  final Value<int> companionsCount;
  final Value<String> idempotencyKey;
  final Value<DateTime?> scannedAt;
  final Value<String> gateName;
  final Value<DateTime> timestamp;
  const CheckInLogsTableCompanion({
    this.id = const Value.absent(),
    this.guestId = const Value.absent(),
    this.guestName = const Value.absent(),
    this.passId = const Value.absent(),
    this.partySize = const Value.absent(),
    this.source = const Value.absent(),
    this.staffId = const Value.absent(),
    this.staffName = const Value.absent(),
    this.companionsCount = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.scannedAt = const Value.absent(),
    this.gateName = const Value.absent(),
    this.timestamp = const Value.absent(),
  });
  CheckInLogsTableCompanion.insert({
    this.id = const Value.absent(),
    this.guestId = const Value.absent(),
    this.guestName = const Value.absent(),
    this.passId = const Value.absent(),
    this.partySize = const Value.absent(),
    this.source = const Value.absent(),
    this.staffId = const Value.absent(),
    this.staffName = const Value.absent(),
    this.companionsCount = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.scannedAt = const Value.absent(),
    this.gateName = const Value.absent(),
    required DateTime timestamp,
  }) : timestamp = Value(timestamp);
  static Insertable<LocalCheckInLog> custom({
    Expression<int>? id,
    Expression<int>? guestId,
    Expression<String>? guestName,
    Expression<int>? passId,
    Expression<int>? partySize,
    Expression<String>? source,
    Expression<int>? staffId,
    Expression<String>? staffName,
    Expression<int>? companionsCount,
    Expression<String>? idempotencyKey,
    Expression<DateTime>? scannedAt,
    Expression<String>? gateName,
    Expression<DateTime>? timestamp,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (guestId != null) 'guest_id': guestId,
      if (guestName != null) 'guest_name': guestName,
      if (passId != null) 'pass_id': passId,
      if (partySize != null) 'party_size': partySize,
      if (source != null) 'source': source,
      if (staffId != null) 'staff_id': staffId,
      if (staffName != null) 'staff_name': staffName,
      if (companionsCount != null) 'companions_count': companionsCount,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (scannedAt != null) 'scanned_at': scannedAt,
      if (gateName != null) 'gate_name': gateName,
      if (timestamp != null) 'timestamp': timestamp,
    });
  }

  CheckInLogsTableCompanion copyWith({
    Value<int>? id,
    Value<int?>? guestId,
    Value<String>? guestName,
    Value<int?>? passId,
    Value<int>? partySize,
    Value<String>? source,
    Value<int?>? staffId,
    Value<String>? staffName,
    Value<int>? companionsCount,
    Value<String>? idempotencyKey,
    Value<DateTime?>? scannedAt,
    Value<String>? gateName,
    Value<DateTime>? timestamp,
  }) {
    return CheckInLogsTableCompanion(
      id: id ?? this.id,
      guestId: guestId ?? this.guestId,
      guestName: guestName ?? this.guestName,
      passId: passId ?? this.passId,
      partySize: partySize ?? this.partySize,
      source: source ?? this.source,
      staffId: staffId ?? this.staffId,
      staffName: staffName ?? this.staffName,
      companionsCount: companionsCount ?? this.companionsCount,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      scannedAt: scannedAt ?? this.scannedAt,
      gateName: gateName ?? this.gateName,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (guestId.present) {
      map['guest_id'] = Variable<int>(guestId.value);
    }
    if (guestName.present) {
      map['guest_name'] = Variable<String>(guestName.value);
    }
    if (passId.present) {
      map['pass_id'] = Variable<int>(passId.value);
    }
    if (partySize.present) {
      map['party_size'] = Variable<int>(partySize.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (staffId.present) {
      map['staff_id'] = Variable<int>(staffId.value);
    }
    if (staffName.present) {
      map['staff_name'] = Variable<String>(staffName.value);
    }
    if (companionsCount.present) {
      map['companions_count'] = Variable<int>(companionsCount.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (scannedAt.present) {
      map['scanned_at'] = Variable<DateTime>(scannedAt.value);
    }
    if (gateName.present) {
      map['gate_name'] = Variable<String>(gateName.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckInLogsTableCompanion(')
          ..write('id: $id, ')
          ..write('guestId: $guestId, ')
          ..write('guestName: $guestName, ')
          ..write('passId: $passId, ')
          ..write('partySize: $partySize, ')
          ..write('source: $source, ')
          ..write('staffId: $staffId, ')
          ..write('staffName: $staffName, ')
          ..write('companionsCount: $companionsCount, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('gateName: $gateName, ')
          ..write('timestamp: $timestamp')
          ..write(')'))
        .toString();
  }
}

class $PendingScansTable extends PendingScans
    with TableInfo<$PendingScansTable, PendingScan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingScansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qrTokenMeta = const VerificationMeta(
    'qrToken',
  );
  @override
  late final GeneratedColumn<String> qrToken = GeneratedColumn<String>(
    'qr_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _companionsCountMeta = const VerificationMeta(
    'companionsCount',
  );
  @override
  late final GeneratedColumn<int> companionsCount = GeneratedColumn<int>(
    'companions_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scannedAtMeta = const VerificationMeta(
    'scannedAt',
  );
  @override
  late final GeneratedColumn<DateTime> scannedAt = GeneratedColumn<DateTime>(
    'scanned_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    idempotencyKey,
    eventId,
    qrToken,
    companionsCount,
    scannedAt,
    syncStatus,
    errorMessage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_scans';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingScan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('qr_token')) {
      context.handle(
        _qrTokenMeta,
        qrToken.isAcceptableOrUnknown(data['qr_token']!, _qrTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_qrTokenMeta);
    }
    if (data.containsKey('companions_count')) {
      context.handle(
        _companionsCountMeta,
        companionsCount.isAcceptableOrUnknown(
          data['companions_count']!,
          _companionsCountMeta,
        ),
      );
    }
    if (data.containsKey('scanned_at')) {
      context.handle(
        _scannedAtMeta,
        scannedAt.isAcceptableOrUnknown(data['scanned_at']!, _scannedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_scannedAtMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idempotencyKey};
  @override
  PendingScan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingScan(
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      qrToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}qr_token'],
      )!,
      companionsCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}companions_count'],
      )!,
      scannedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scanned_at'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
    );
  }

  @override
  $PendingScansTable createAlias(String alias) {
    return $PendingScansTable(attachedDatabase, alias);
  }
}

class PendingScan extends DataClass implements Insertable<PendingScan> {
  final String idempotencyKey;
  final int eventId;
  final String qrToken;
  final int companionsCount;
  final DateTime scannedAt;
  final String syncStatus;
  final String? errorMessage;
  const PendingScan({
    required this.idempotencyKey,
    required this.eventId,
    required this.qrToken,
    required this.companionsCount,
    required this.scannedAt,
    required this.syncStatus,
    this.errorMessage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['event_id'] = Variable<int>(eventId);
    map['qr_token'] = Variable<String>(qrToken);
    map['companions_count'] = Variable<int>(companionsCount);
    map['scanned_at'] = Variable<DateTime>(scannedAt);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    return map;
  }

  PendingScansCompanion toCompanion(bool nullToAbsent) {
    return PendingScansCompanion(
      idempotencyKey: Value(idempotencyKey),
      eventId: Value(eventId),
      qrToken: Value(qrToken),
      companionsCount: Value(companionsCount),
      scannedAt: Value(scannedAt),
      syncStatus: Value(syncStatus),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
    );
  }

  factory PendingScan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingScan(
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      eventId: serializer.fromJson<int>(json['eventId']),
      qrToken: serializer.fromJson<String>(json['qrToken']),
      companionsCount: serializer.fromJson<int>(json['companionsCount']),
      scannedAt: serializer.fromJson<DateTime>(json['scannedAt']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'eventId': serializer.toJson<int>(eventId),
      'qrToken': serializer.toJson<String>(qrToken),
      'companionsCount': serializer.toJson<int>(companionsCount),
      'scannedAt': serializer.toJson<DateTime>(scannedAt),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'errorMessage': serializer.toJson<String?>(errorMessage),
    };
  }

  PendingScan copyWith({
    String? idempotencyKey,
    int? eventId,
    String? qrToken,
    int? companionsCount,
    DateTime? scannedAt,
    String? syncStatus,
    Value<String?> errorMessage = const Value.absent(),
  }) => PendingScan(
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    eventId: eventId ?? this.eventId,
    qrToken: qrToken ?? this.qrToken,
    companionsCount: companionsCount ?? this.companionsCount,
    scannedAt: scannedAt ?? this.scannedAt,
    syncStatus: syncStatus ?? this.syncStatus,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
  );
  PendingScan copyWithCompanion(PendingScansCompanion data) {
    return PendingScan(
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      qrToken: data.qrToken.present ? data.qrToken.value : this.qrToken,
      companionsCount: data.companionsCount.present
          ? data.companionsCount.value
          : this.companionsCount,
      scannedAt: data.scannedAt.present ? data.scannedAt.value : this.scannedAt,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingScan(')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('eventId: $eventId, ')
          ..write('qrToken: $qrToken, ')
          ..write('companionsCount: $companionsCount, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('errorMessage: $errorMessage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idempotencyKey,
    eventId,
    qrToken,
    companionsCount,
    scannedAt,
    syncStatus,
    errorMessage,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingScan &&
          other.idempotencyKey == this.idempotencyKey &&
          other.eventId == this.eventId &&
          other.qrToken == this.qrToken &&
          other.companionsCount == this.companionsCount &&
          other.scannedAt == this.scannedAt &&
          other.syncStatus == this.syncStatus &&
          other.errorMessage == this.errorMessage);
}

class PendingScansCompanion extends UpdateCompanion<PendingScan> {
  final Value<String> idempotencyKey;
  final Value<int> eventId;
  final Value<String> qrToken;
  final Value<int> companionsCount;
  final Value<DateTime> scannedAt;
  final Value<String> syncStatus;
  final Value<String?> errorMessage;
  final Value<int> rowid;
  const PendingScansCompanion({
    this.idempotencyKey = const Value.absent(),
    this.eventId = const Value.absent(),
    this.qrToken = const Value.absent(),
    this.companionsCount = const Value.absent(),
    this.scannedAt = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingScansCompanion.insert({
    required String idempotencyKey,
    required int eventId,
    required String qrToken,
    this.companionsCount = const Value.absent(),
    required DateTime scannedAt,
    this.syncStatus = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : idempotencyKey = Value(idempotencyKey),
       eventId = Value(eventId),
       qrToken = Value(qrToken),
       scannedAt = Value(scannedAt);
  static Insertable<PendingScan> custom({
    Expression<String>? idempotencyKey,
    Expression<int>? eventId,
    Expression<String>? qrToken,
    Expression<int>? companionsCount,
    Expression<DateTime>? scannedAt,
    Expression<String>? syncStatus,
    Expression<String>? errorMessage,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (eventId != null) 'event_id': eventId,
      if (qrToken != null) 'qr_token': qrToken,
      if (companionsCount != null) 'companions_count': companionsCount,
      if (scannedAt != null) 'scanned_at': scannedAt,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (errorMessage != null) 'error_message': errorMessage,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingScansCompanion copyWith({
    Value<String>? idempotencyKey,
    Value<int>? eventId,
    Value<String>? qrToken,
    Value<int>? companionsCount,
    Value<DateTime>? scannedAt,
    Value<String>? syncStatus,
    Value<String?>? errorMessage,
    Value<int>? rowid,
  }) {
    return PendingScansCompanion(
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      eventId: eventId ?? this.eventId,
      qrToken: qrToken ?? this.qrToken,
      companionsCount: companionsCount ?? this.companionsCount,
      scannedAt: scannedAt ?? this.scannedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (qrToken.present) {
      map['qr_token'] = Variable<String>(qrToken.value);
    }
    if (companionsCount.present) {
      map['companions_count'] = Variable<int>(companionsCount.value);
    }
    if (scannedAt.present) {
      map['scanned_at'] = Variable<DateTime>(scannedAt.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingScansCompanion(')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('eventId: $eventId, ')
          ..write('qrToken: $qrToken, ')
          ..write('companionsCount: $companionsCount, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingPassEntriesTable extends PendingPassEntries
    with TableInfo<$PendingPassEntriesTable, PendingPassEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingPassEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _passTokenMeta = const VerificationMeta(
    'passToken',
  );
  @override
  late final GeneratedColumn<String> passToken = GeneratedColumn<String>(
    'pass_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _partySizeMeta = const VerificationMeta(
    'partySize',
  );
  @override
  late final GeneratedColumn<int> partySize = GeneratedColumn<int>(
    'party_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('scan'),
  );
  static const VerificationMeta _scannedAtMeta = const VerificationMeta(
    'scannedAt',
  );
  @override
  late final GeneratedColumn<DateTime> scannedAt = GeneratedColumn<DateTime>(
    'scanned_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gateNameMeta = const VerificationMeta(
    'gateName',
  );
  @override
  late final GeneratedColumn<String> gateName = GeneratedColumn<String>(
    'gate_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    idempotencyKey,
    eventId,
    passToken,
    partySize,
    source,
    scannedAt,
    gateName,
    syncStatus,
    errorMessage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_pass_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingPassEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('pass_token')) {
      context.handle(
        _passTokenMeta,
        passToken.isAcceptableOrUnknown(data['pass_token']!, _passTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_passTokenMeta);
    }
    if (data.containsKey('party_size')) {
      context.handle(
        _partySizeMeta,
        partySize.isAcceptableOrUnknown(data['party_size']!, _partySizeMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('scanned_at')) {
      context.handle(
        _scannedAtMeta,
        scannedAt.isAcceptableOrUnknown(data['scanned_at']!, _scannedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_scannedAtMeta);
    }
    if (data.containsKey('gate_name')) {
      context.handle(
        _gateNameMeta,
        gateName.isAcceptableOrUnknown(data['gate_name']!, _gateNameMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idempotencyKey};
  @override
  PendingPassEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingPassEntry(
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      passToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pass_token'],
      )!,
      partySize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}party_size'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      scannedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scanned_at'],
      )!,
      gateName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gate_name'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
    );
  }

  @override
  $PendingPassEntriesTable createAlias(String alias) {
    return $PendingPassEntriesTable(attachedDatabase, alias);
  }
}

class PendingPassEntry extends DataClass
    implements Insertable<PendingPassEntry> {
  final String idempotencyKey;
  final int eventId;
  final String passToken;
  final int partySize;
  final String source;
  final DateTime scannedAt;
  final String gateName;
  final String syncStatus;
  final String? errorMessage;
  const PendingPassEntry({
    required this.idempotencyKey,
    required this.eventId,
    required this.passToken,
    required this.partySize,
    required this.source,
    required this.scannedAt,
    required this.gateName,
    required this.syncStatus,
    this.errorMessage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['event_id'] = Variable<int>(eventId);
    map['pass_token'] = Variable<String>(passToken);
    map['party_size'] = Variable<int>(partySize);
    map['source'] = Variable<String>(source);
    map['scanned_at'] = Variable<DateTime>(scannedAt);
    map['gate_name'] = Variable<String>(gateName);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    return map;
  }

  PendingPassEntriesCompanion toCompanion(bool nullToAbsent) {
    return PendingPassEntriesCompanion(
      idempotencyKey: Value(idempotencyKey),
      eventId: Value(eventId),
      passToken: Value(passToken),
      partySize: Value(partySize),
      source: Value(source),
      scannedAt: Value(scannedAt),
      gateName: Value(gateName),
      syncStatus: Value(syncStatus),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
    );
  }

  factory PendingPassEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingPassEntry(
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      eventId: serializer.fromJson<int>(json['eventId']),
      passToken: serializer.fromJson<String>(json['passToken']),
      partySize: serializer.fromJson<int>(json['partySize']),
      source: serializer.fromJson<String>(json['source']),
      scannedAt: serializer.fromJson<DateTime>(json['scannedAt']),
      gateName: serializer.fromJson<String>(json['gateName']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'eventId': serializer.toJson<int>(eventId),
      'passToken': serializer.toJson<String>(passToken),
      'partySize': serializer.toJson<int>(partySize),
      'source': serializer.toJson<String>(source),
      'scannedAt': serializer.toJson<DateTime>(scannedAt),
      'gateName': serializer.toJson<String>(gateName),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'errorMessage': serializer.toJson<String?>(errorMessage),
    };
  }

  PendingPassEntry copyWith({
    String? idempotencyKey,
    int? eventId,
    String? passToken,
    int? partySize,
    String? source,
    DateTime? scannedAt,
    String? gateName,
    String? syncStatus,
    Value<String?> errorMessage = const Value.absent(),
  }) => PendingPassEntry(
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    eventId: eventId ?? this.eventId,
    passToken: passToken ?? this.passToken,
    partySize: partySize ?? this.partySize,
    source: source ?? this.source,
    scannedAt: scannedAt ?? this.scannedAt,
    gateName: gateName ?? this.gateName,
    syncStatus: syncStatus ?? this.syncStatus,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
  );
  PendingPassEntry copyWithCompanion(PendingPassEntriesCompanion data) {
    return PendingPassEntry(
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      passToken: data.passToken.present ? data.passToken.value : this.passToken,
      partySize: data.partySize.present ? data.partySize.value : this.partySize,
      source: data.source.present ? data.source.value : this.source,
      scannedAt: data.scannedAt.present ? data.scannedAt.value : this.scannedAt,
      gateName: data.gateName.present ? data.gateName.value : this.gateName,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingPassEntry(')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('eventId: $eventId, ')
          ..write('passToken: $passToken, ')
          ..write('partySize: $partySize, ')
          ..write('source: $source, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('gateName: $gateName, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('errorMessage: $errorMessage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idempotencyKey,
    eventId,
    passToken,
    partySize,
    source,
    scannedAt,
    gateName,
    syncStatus,
    errorMessage,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingPassEntry &&
          other.idempotencyKey == this.idempotencyKey &&
          other.eventId == this.eventId &&
          other.passToken == this.passToken &&
          other.partySize == this.partySize &&
          other.source == this.source &&
          other.scannedAt == this.scannedAt &&
          other.gateName == this.gateName &&
          other.syncStatus == this.syncStatus &&
          other.errorMessage == this.errorMessage);
}

class PendingPassEntriesCompanion extends UpdateCompanion<PendingPassEntry> {
  final Value<String> idempotencyKey;
  final Value<int> eventId;
  final Value<String> passToken;
  final Value<int> partySize;
  final Value<String> source;
  final Value<DateTime> scannedAt;
  final Value<String> gateName;
  final Value<String> syncStatus;
  final Value<String?> errorMessage;
  final Value<int> rowid;
  const PendingPassEntriesCompanion({
    this.idempotencyKey = const Value.absent(),
    this.eventId = const Value.absent(),
    this.passToken = const Value.absent(),
    this.partySize = const Value.absent(),
    this.source = const Value.absent(),
    this.scannedAt = const Value.absent(),
    this.gateName = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingPassEntriesCompanion.insert({
    required String idempotencyKey,
    required int eventId,
    required String passToken,
    this.partySize = const Value.absent(),
    this.source = const Value.absent(),
    required DateTime scannedAt,
    this.gateName = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : idempotencyKey = Value(idempotencyKey),
       eventId = Value(eventId),
       passToken = Value(passToken),
       scannedAt = Value(scannedAt);
  static Insertable<PendingPassEntry> custom({
    Expression<String>? idempotencyKey,
    Expression<int>? eventId,
    Expression<String>? passToken,
    Expression<int>? partySize,
    Expression<String>? source,
    Expression<DateTime>? scannedAt,
    Expression<String>? gateName,
    Expression<String>? syncStatus,
    Expression<String>? errorMessage,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (eventId != null) 'event_id': eventId,
      if (passToken != null) 'pass_token': passToken,
      if (partySize != null) 'party_size': partySize,
      if (source != null) 'source': source,
      if (scannedAt != null) 'scanned_at': scannedAt,
      if (gateName != null) 'gate_name': gateName,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (errorMessage != null) 'error_message': errorMessage,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingPassEntriesCompanion copyWith({
    Value<String>? idempotencyKey,
    Value<int>? eventId,
    Value<String>? passToken,
    Value<int>? partySize,
    Value<String>? source,
    Value<DateTime>? scannedAt,
    Value<String>? gateName,
    Value<String>? syncStatus,
    Value<String?>? errorMessage,
    Value<int>? rowid,
  }) {
    return PendingPassEntriesCompanion(
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      eventId: eventId ?? this.eventId,
      passToken: passToken ?? this.passToken,
      partySize: partySize ?? this.partySize,
      source: source ?? this.source,
      scannedAt: scannedAt ?? this.scannedAt,
      gateName: gateName ?? this.gateName,
      syncStatus: syncStatus ?? this.syncStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (passToken.present) {
      map['pass_token'] = Variable<String>(passToken.value);
    }
    if (partySize.present) {
      map['party_size'] = Variable<int>(partySize.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (scannedAt.present) {
      map['scanned_at'] = Variable<DateTime>(scannedAt.value);
    }
    if (gateName.present) {
      map['gate_name'] = Variable<String>(gateName.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingPassEntriesCompanion(')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('eventId: $eventId, ')
          ..write('passToken: $passToken, ')
          ..write('partySize: $partySize, ')
          ..write('source: $source, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('gateName: $gateName, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetadataTableTable extends SyncMetadataTable
    with TableInfo<$SyncMetadataTableTable, LocalSyncMetadata> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetadataTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  @override
  late final GeneratedColumn<BigInt> cursor = GeneratedColumn<BigInt>(
    'cursor',
    aliasedName,
    false,
    type: DriftSqlType.bigInt,
    requiredDuringInsert: false,
    defaultValue: Constant(BigInt.zero),
  );
  static const VerificationMeta _serverTimeMeta = const VerificationMeta(
    'serverTime',
  );
  @override
  late final GeneratedColumn<String> serverTime = GeneratedColumn<String>(
    'server_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastBootstrapAtMeta = const VerificationMeta(
    'lastBootstrapAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastBootstrapAt =
      GeneratedColumn<DateTime>(
        'last_bootstrap_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastSyncAtMeta = const VerificationMeta(
    'lastSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncAt = GeneratedColumn<DateTime>(
    'last_sync_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _directoryModeMeta = const VerificationMeta(
    'directoryMode',
  );
  @override
  late final GeneratedColumn<String> directoryMode = GeneratedColumn<String>(
    'directory_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('full'),
  );
  static const VerificationMeta _directoryTotalMeta = const VerificationMeta(
    'directoryTotal',
  );
  @override
  late final GeneratedColumn<int> directoryTotal = GeneratedColumn<int>(
    'directory_total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    key,
    cursor,
    serverTime,
    lastBootstrapAt,
    lastSyncAt,
    directoryMode,
    directoryTotal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSyncMetadata> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    }
    if (data.containsKey('server_time')) {
      context.handle(
        _serverTimeMeta,
        serverTime.isAcceptableOrUnknown(data['server_time']!, _serverTimeMeta),
      );
    }
    if (data.containsKey('last_bootstrap_at')) {
      context.handle(
        _lastBootstrapAtMeta,
        lastBootstrapAt.isAcceptableOrUnknown(
          data['last_bootstrap_at']!,
          _lastBootstrapAtMeta,
        ),
      );
    }
    if (data.containsKey('last_sync_at')) {
      context.handle(
        _lastSyncAtMeta,
        lastSyncAt.isAcceptableOrUnknown(
          data['last_sync_at']!,
          _lastSyncAtMeta,
        ),
      );
    }
    if (data.containsKey('directory_mode')) {
      context.handle(
        _directoryModeMeta,
        directoryMode.isAcceptableOrUnknown(
          data['directory_mode']!,
          _directoryModeMeta,
        ),
      );
    }
    if (data.containsKey('directory_total')) {
      context.handle(
        _directoryTotalMeta,
        directoryTotal.isAcceptableOrUnknown(
          data['directory_total']!,
          _directoryTotalMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalSyncMetadata map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSyncMetadata(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.bigInt,
        data['${effectivePrefix}cursor'],
      )!,
      serverTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_time'],
      ),
      lastBootstrapAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_bootstrap_at'],
      ),
      lastSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_sync_at'],
      ),
      directoryMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}directory_mode'],
      )!,
      directoryTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}directory_total'],
      )!,
    );
  }

  @override
  $SyncMetadataTableTable createAlias(String alias) {
    return $SyncMetadataTableTable(attachedDatabase, alias);
  }
}

class LocalSyncMetadata extends DataClass
    implements Insertable<LocalSyncMetadata> {
  final String key;
  final BigInt cursor;
  final String? serverTime;
  final DateTime? lastBootstrapAt;
  final DateTime? lastSyncAt;
  final String directoryMode;
  final int directoryTotal;
  const LocalSyncMetadata({
    required this.key,
    required this.cursor,
    this.serverTime,
    this.lastBootstrapAt,
    this.lastSyncAt,
    required this.directoryMode,
    required this.directoryTotal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['cursor'] = Variable<BigInt>(cursor);
    if (!nullToAbsent || serverTime != null) {
      map['server_time'] = Variable<String>(serverTime);
    }
    if (!nullToAbsent || lastBootstrapAt != null) {
      map['last_bootstrap_at'] = Variable<DateTime>(lastBootstrapAt);
    }
    if (!nullToAbsent || lastSyncAt != null) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt);
    }
    map['directory_mode'] = Variable<String>(directoryMode);
    map['directory_total'] = Variable<int>(directoryTotal);
    return map;
  }

  SyncMetadataTableCompanion toCompanion(bool nullToAbsent) {
    return SyncMetadataTableCompanion(
      key: Value(key),
      cursor: Value(cursor),
      serverTime: serverTime == null && nullToAbsent
          ? const Value.absent()
          : Value(serverTime),
      lastBootstrapAt: lastBootstrapAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastBootstrapAt),
      lastSyncAt: lastSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncAt),
      directoryMode: Value(directoryMode),
      directoryTotal: Value(directoryTotal),
    );
  }

  factory LocalSyncMetadata.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSyncMetadata(
      key: serializer.fromJson<String>(json['key']),
      cursor: serializer.fromJson<BigInt>(json['cursor']),
      serverTime: serializer.fromJson<String?>(json['serverTime']),
      lastBootstrapAt: serializer.fromJson<DateTime?>(json['lastBootstrapAt']),
      lastSyncAt: serializer.fromJson<DateTime?>(json['lastSyncAt']),
      directoryMode: serializer.fromJson<String>(json['directoryMode']),
      directoryTotal: serializer.fromJson<int>(json['directoryTotal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'cursor': serializer.toJson<BigInt>(cursor),
      'serverTime': serializer.toJson<String?>(serverTime),
      'lastBootstrapAt': serializer.toJson<DateTime?>(lastBootstrapAt),
      'lastSyncAt': serializer.toJson<DateTime?>(lastSyncAt),
      'directoryMode': serializer.toJson<String>(directoryMode),
      'directoryTotal': serializer.toJson<int>(directoryTotal),
    };
  }

  LocalSyncMetadata copyWith({
    String? key,
    BigInt? cursor,
    Value<String?> serverTime = const Value.absent(),
    Value<DateTime?> lastBootstrapAt = const Value.absent(),
    Value<DateTime?> lastSyncAt = const Value.absent(),
    String? directoryMode,
    int? directoryTotal,
  }) => LocalSyncMetadata(
    key: key ?? this.key,
    cursor: cursor ?? this.cursor,
    serverTime: serverTime.present ? serverTime.value : this.serverTime,
    lastBootstrapAt: lastBootstrapAt.present
        ? lastBootstrapAt.value
        : this.lastBootstrapAt,
    lastSyncAt: lastSyncAt.present ? lastSyncAt.value : this.lastSyncAt,
    directoryMode: directoryMode ?? this.directoryMode,
    directoryTotal: directoryTotal ?? this.directoryTotal,
  );
  LocalSyncMetadata copyWithCompanion(SyncMetadataTableCompanion data) {
    return LocalSyncMetadata(
      key: data.key.present ? data.key.value : this.key,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
      serverTime: data.serverTime.present
          ? data.serverTime.value
          : this.serverTime,
      lastBootstrapAt: data.lastBootstrapAt.present
          ? data.lastBootstrapAt.value
          : this.lastBootstrapAt,
      lastSyncAt: data.lastSyncAt.present
          ? data.lastSyncAt.value
          : this.lastSyncAt,
      directoryMode: data.directoryMode.present
          ? data.directoryMode.value
          : this.directoryMode,
      directoryTotal: data.directoryTotal.present
          ? data.directoryTotal.value
          : this.directoryTotal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSyncMetadata(')
          ..write('key: $key, ')
          ..write('cursor: $cursor, ')
          ..write('serverTime: $serverTime, ')
          ..write('lastBootstrapAt: $lastBootstrapAt, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('directoryMode: $directoryMode, ')
          ..write('directoryTotal: $directoryTotal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    key,
    cursor,
    serverTime,
    lastBootstrapAt,
    lastSyncAt,
    directoryMode,
    directoryTotal,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSyncMetadata &&
          other.key == this.key &&
          other.cursor == this.cursor &&
          other.serverTime == this.serverTime &&
          other.lastBootstrapAt == this.lastBootstrapAt &&
          other.lastSyncAt == this.lastSyncAt &&
          other.directoryMode == this.directoryMode &&
          other.directoryTotal == this.directoryTotal);
}

class SyncMetadataTableCompanion extends UpdateCompanion<LocalSyncMetadata> {
  final Value<String> key;
  final Value<BigInt> cursor;
  final Value<String?> serverTime;
  final Value<DateTime?> lastBootstrapAt;
  final Value<DateTime?> lastSyncAt;
  final Value<String> directoryMode;
  final Value<int> directoryTotal;
  final Value<int> rowid;
  const SyncMetadataTableCompanion({
    this.key = const Value.absent(),
    this.cursor = const Value.absent(),
    this.serverTime = const Value.absent(),
    this.lastBootstrapAt = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.directoryMode = const Value.absent(),
    this.directoryTotal = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetadataTableCompanion.insert({
    required String key,
    this.cursor = const Value.absent(),
    this.serverTime = const Value.absent(),
    this.lastBootstrapAt = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.directoryMode = const Value.absent(),
    this.directoryTotal = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<LocalSyncMetadata> custom({
    Expression<String>? key,
    Expression<BigInt>? cursor,
    Expression<String>? serverTime,
    Expression<DateTime>? lastBootstrapAt,
    Expression<DateTime>? lastSyncAt,
    Expression<String>? directoryMode,
    Expression<int>? directoryTotal,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (cursor != null) 'cursor': cursor,
      if (serverTime != null) 'server_time': serverTime,
      if (lastBootstrapAt != null) 'last_bootstrap_at': lastBootstrapAt,
      if (lastSyncAt != null) 'last_sync_at': lastSyncAt,
      if (directoryMode != null) 'directory_mode': directoryMode,
      if (directoryTotal != null) 'directory_total': directoryTotal,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetadataTableCompanion copyWith({
    Value<String>? key,
    Value<BigInt>? cursor,
    Value<String?>? serverTime,
    Value<DateTime?>? lastBootstrapAt,
    Value<DateTime?>? lastSyncAt,
    Value<String>? directoryMode,
    Value<int>? directoryTotal,
    Value<int>? rowid,
  }) {
    return SyncMetadataTableCompanion(
      key: key ?? this.key,
      cursor: cursor ?? this.cursor,
      serverTime: serverTime ?? this.serverTime,
      lastBootstrapAt: lastBootstrapAt ?? this.lastBootstrapAt,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      directoryMode: directoryMode ?? this.directoryMode,
      directoryTotal: directoryTotal ?? this.directoryTotal,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (cursor.present) {
      map['cursor'] = Variable<BigInt>(cursor.value);
    }
    if (serverTime.present) {
      map['server_time'] = Variable<String>(serverTime.value);
    }
    if (lastBootstrapAt.present) {
      map['last_bootstrap_at'] = Variable<DateTime>(lastBootstrapAt.value);
    }
    if (lastSyncAt.present) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt.value);
    }
    if (directoryMode.present) {
      map['directory_mode'] = Variable<String>(directoryMode.value);
    }
    if (directoryTotal.present) {
      map['directory_total'] = Variable<int>(directoryTotal.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataTableCompanion(')
          ..write('key: $key, ')
          ..write('cursor: $cursor, ')
          ..write('serverTime: $serverTime, ')
          ..write('lastBootstrapAt: $lastBootstrapAt, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('directoryMode: $directoryMode, ')
          ..write('directoryTotal: $directoryTotal, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxMutationsTableTable extends OutboxMutationsTable
    with TableInfo<$OutboxMutationsTableTable, LocalOutboxMutation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxMutationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endpointMeta = const VerificationMeta(
    'endpoint',
  );
  @override
  late final GeneratedColumn<String> endpoint = GeneratedColumn<String>(
    'endpoint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _httpMethodMeta = const VerificationMeta(
    'httpMethod',
  );
  @override
  late final GeneratedColumn<String> httpMethod = GeneratedColumn<String>(
    'http_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _expectedVersionMeta = const VerificationMeta(
    'expectedVersion',
  );
  @override
  late final GeneratedColumn<int> expectedVersion = GeneratedColumn<int>(
    'expected_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    idempotencyKey,
    endpoint,
    httpMethod,
    payloadJson,
    expectedVersion,
    createdAt,
    attempts,
    status,
    errorMessage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_mutations';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalOutboxMutation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('endpoint')) {
      context.handle(
        _endpointMeta,
        endpoint.isAcceptableOrUnknown(data['endpoint']!, _endpointMeta),
      );
    } else if (isInserting) {
      context.missing(_endpointMeta);
    }
    if (data.containsKey('http_method')) {
      context.handle(
        _httpMethodMeta,
        httpMethod.isAcceptableOrUnknown(data['http_method']!, _httpMethodMeta),
      );
    } else if (isInserting) {
      context.missing(_httpMethodMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    }
    if (data.containsKey('expected_version')) {
      context.handle(
        _expectedVersionMeta,
        expectedVersion.isAcceptableOrUnknown(
          data['expected_version']!,
          _expectedVersionMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {idempotencyKey},
  ];
  @override
  LocalOutboxMutation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalOutboxMutation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      endpoint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}endpoint'],
      )!,
      httpMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}http_method'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      expectedVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
    );
  }

  @override
  $OutboxMutationsTableTable createAlias(String alias) {
    return $OutboxMutationsTableTable(attachedDatabase, alias);
  }
}

class LocalOutboxMutation extends DataClass
    implements Insertable<LocalOutboxMutation> {
  final int id;
  final String idempotencyKey;
  final String endpoint;
  final String httpMethod;
  final String payloadJson;
  final int expectedVersion;
  final DateTime createdAt;
  final int attempts;
  final String status;
  final String? errorMessage;
  const LocalOutboxMutation({
    required this.id,
    required this.idempotencyKey,
    required this.endpoint,
    required this.httpMethod,
    required this.payloadJson,
    required this.expectedVersion,
    required this.createdAt,
    required this.attempts,
    required this.status,
    this.errorMessage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['endpoint'] = Variable<String>(endpoint);
    map['http_method'] = Variable<String>(httpMethod);
    map['payload_json'] = Variable<String>(payloadJson);
    map['expected_version'] = Variable<int>(expectedVersion);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['attempts'] = Variable<int>(attempts);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    return map;
  }

  OutboxMutationsTableCompanion toCompanion(bool nullToAbsent) {
    return OutboxMutationsTableCompanion(
      id: Value(id),
      idempotencyKey: Value(idempotencyKey),
      endpoint: Value(endpoint),
      httpMethod: Value(httpMethod),
      payloadJson: Value(payloadJson),
      expectedVersion: Value(expectedVersion),
      createdAt: Value(createdAt),
      attempts: Value(attempts),
      status: Value(status),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
    );
  }

  factory LocalOutboxMutation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalOutboxMutation(
      id: serializer.fromJson<int>(json['id']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      endpoint: serializer.fromJson<String>(json['endpoint']),
      httpMethod: serializer.fromJson<String>(json['httpMethod']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      expectedVersion: serializer.fromJson<int>(json['expectedVersion']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
      status: serializer.fromJson<String>(json['status']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'endpoint': serializer.toJson<String>(endpoint),
      'httpMethod': serializer.toJson<String>(httpMethod),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'expectedVersion': serializer.toJson<int>(expectedVersion),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'attempts': serializer.toJson<int>(attempts),
      'status': serializer.toJson<String>(status),
      'errorMessage': serializer.toJson<String?>(errorMessage),
    };
  }

  LocalOutboxMutation copyWith({
    int? id,
    String? idempotencyKey,
    String? endpoint,
    String? httpMethod,
    String? payloadJson,
    int? expectedVersion,
    DateTime? createdAt,
    int? attempts,
    String? status,
    Value<String?> errorMessage = const Value.absent(),
  }) => LocalOutboxMutation(
    id: id ?? this.id,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    endpoint: endpoint ?? this.endpoint,
    httpMethod: httpMethod ?? this.httpMethod,
    payloadJson: payloadJson ?? this.payloadJson,
    expectedVersion: expectedVersion ?? this.expectedVersion,
    createdAt: createdAt ?? this.createdAt,
    attempts: attempts ?? this.attempts,
    status: status ?? this.status,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
  );
  LocalOutboxMutation copyWithCompanion(OutboxMutationsTableCompanion data) {
    return LocalOutboxMutation(
      id: data.id.present ? data.id.value : this.id,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      endpoint: data.endpoint.present ? data.endpoint.value : this.endpoint,
      httpMethod: data.httpMethod.present
          ? data.httpMethod.value
          : this.httpMethod,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      expectedVersion: data.expectedVersion.present
          ? data.expectedVersion.value
          : this.expectedVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      status: data.status.present ? data.status.value : this.status,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalOutboxMutation(')
          ..write('id: $id, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('endpoint: $endpoint, ')
          ..write('httpMethod: $httpMethod, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('expectedVersion: $expectedVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    idempotencyKey,
    endpoint,
    httpMethod,
    payloadJson,
    expectedVersion,
    createdAt,
    attempts,
    status,
    errorMessage,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalOutboxMutation &&
          other.id == this.id &&
          other.idempotencyKey == this.idempotencyKey &&
          other.endpoint == this.endpoint &&
          other.httpMethod == this.httpMethod &&
          other.payloadJson == this.payloadJson &&
          other.expectedVersion == this.expectedVersion &&
          other.createdAt == this.createdAt &&
          other.attempts == this.attempts &&
          other.status == this.status &&
          other.errorMessage == this.errorMessage);
}

class OutboxMutationsTableCompanion
    extends UpdateCompanion<LocalOutboxMutation> {
  final Value<int> id;
  final Value<String> idempotencyKey;
  final Value<String> endpoint;
  final Value<String> httpMethod;
  final Value<String> payloadJson;
  final Value<int> expectedVersion;
  final Value<DateTime> createdAt;
  final Value<int> attempts;
  final Value<String> status;
  final Value<String?> errorMessage;
  const OutboxMutationsTableCompanion({
    this.id = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.endpoint = const Value.absent(),
    this.httpMethod = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.expectedVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.status = const Value.absent(),
    this.errorMessage = const Value.absent(),
  });
  OutboxMutationsTableCompanion.insert({
    this.id = const Value.absent(),
    required String idempotencyKey,
    required String endpoint,
    required String httpMethod,
    this.payloadJson = const Value.absent(),
    this.expectedVersion = const Value.absent(),
    required DateTime createdAt,
    this.attempts = const Value.absent(),
    this.status = const Value.absent(),
    this.errorMessage = const Value.absent(),
  }) : idempotencyKey = Value(idempotencyKey),
       endpoint = Value(endpoint),
       httpMethod = Value(httpMethod),
       createdAt = Value(createdAt);
  static Insertable<LocalOutboxMutation> custom({
    Expression<int>? id,
    Expression<String>? idempotencyKey,
    Expression<String>? endpoint,
    Expression<String>? httpMethod,
    Expression<String>? payloadJson,
    Expression<int>? expectedVersion,
    Expression<DateTime>? createdAt,
    Expression<int>? attempts,
    Expression<String>? status,
    Expression<String>? errorMessage,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (endpoint != null) 'endpoint': endpoint,
      if (httpMethod != null) 'http_method': httpMethod,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (expectedVersion != null) 'expected_version': expectedVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (attempts != null) 'attempts': attempts,
      if (status != null) 'status': status,
      if (errorMessage != null) 'error_message': errorMessage,
    });
  }

  OutboxMutationsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? idempotencyKey,
    Value<String>? endpoint,
    Value<String>? httpMethod,
    Value<String>? payloadJson,
    Value<int>? expectedVersion,
    Value<DateTime>? createdAt,
    Value<int>? attempts,
    Value<String>? status,
    Value<String?>? errorMessage,
  }) {
    return OutboxMutationsTableCompanion(
      id: id ?? this.id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      endpoint: endpoint ?? this.endpoint,
      httpMethod: httpMethod ?? this.httpMethod,
      payloadJson: payloadJson ?? this.payloadJson,
      expectedVersion: expectedVersion ?? this.expectedVersion,
      createdAt: createdAt ?? this.createdAt,
      attempts: attempts ?? this.attempts,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (endpoint.present) {
      map['endpoint'] = Variable<String>(endpoint.value);
    }
    if (httpMethod.present) {
      map['http_method'] = Variable<String>(httpMethod.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (expectedVersion.present) {
      map['expected_version'] = Variable<int>(expectedVersion.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxMutationsTableCompanion(')
          ..write('id: $id, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('endpoint: $endpoint, ')
          ..write('httpMethod: $httpMethod, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('expectedVersion: $expectedVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage')
          ..write(')'))
        .toString();
  }
}

class $LoadedRangesTableTable extends LoadedRangesTable
    with TableInfo<$LoadedRangesTableTable, LocalLoadedRange> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LoadedRangesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
    'end_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _loadedAtMeta = const VerificationMeta(
    'loadedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loadedAt = GeneratedColumn<DateTime>(
    'loaded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, startDate, endDate, loadedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'loaded_ranges';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalLoadedRange> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    } else if (isInserting) {
      context.missing(_endDateMeta);
    }
    if (data.containsKey('loaded_at')) {
      context.handle(
        _loadedAtMeta,
        loadedAt.isAcceptableOrUnknown(data['loaded_at']!, _loadedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_loadedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalLoadedRange map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalLoadedRange(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_date'],
      )!,
      loadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}loaded_at'],
      )!,
    );
  }

  @override
  $LoadedRangesTableTable createAlias(String alias) {
    return $LoadedRangesTableTable(attachedDatabase, alias);
  }
}

class LocalLoadedRange extends DataClass
    implements Insertable<LocalLoadedRange> {
  final int id;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime loadedAt;
  const LocalLoadedRange({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.loadedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['start_date'] = Variable<DateTime>(startDate);
    map['end_date'] = Variable<DateTime>(endDate);
    map['loaded_at'] = Variable<DateTime>(loadedAt);
    return map;
  }

  LoadedRangesTableCompanion toCompanion(bool nullToAbsent) {
    return LoadedRangesTableCompanion(
      id: Value(id),
      startDate: Value(startDate),
      endDate: Value(endDate),
      loadedAt: Value(loadedAt),
    );
  }

  factory LocalLoadedRange.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalLoadedRange(
      id: serializer.fromJson<int>(json['id']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime>(json['endDate']),
      loadedAt: serializer.fromJson<DateTime>(json['loadedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime>(endDate),
      'loadedAt': serializer.toJson<DateTime>(loadedAt),
    };
  }

  LocalLoadedRange copyWith({
    int? id,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? loadedAt,
  }) => LocalLoadedRange(
    id: id ?? this.id,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    loadedAt: loadedAt ?? this.loadedAt,
  );
  LocalLoadedRange copyWithCompanion(LoadedRangesTableCompanion data) {
    return LocalLoadedRange(
      id: data.id.present ? data.id.value : this.id,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      loadedAt: data.loadedAt.present ? data.loadedAt.value : this.loadedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalLoadedRange(')
          ..write('id: $id, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('loadedAt: $loadedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startDate, endDate, loadedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalLoadedRange &&
          other.id == this.id &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.loadedAt == this.loadedAt);
}

class LoadedRangesTableCompanion extends UpdateCompanion<LocalLoadedRange> {
  final Value<int> id;
  final Value<DateTime> startDate;
  final Value<DateTime> endDate;
  final Value<DateTime> loadedAt;
  const LoadedRangesTableCompanion({
    this.id = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.loadedAt = const Value.absent(),
  });
  LoadedRangesTableCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startDate,
    required DateTime endDate,
    required DateTime loadedAt,
  }) : startDate = Value(startDate),
       endDate = Value(endDate),
       loadedAt = Value(loadedAt);
  static Insertable<LocalLoadedRange> custom({
    Expression<int>? id,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<DateTime>? loadedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (loadedAt != null) 'loaded_at': loadedAt,
    });
  }

  LoadedRangesTableCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? startDate,
    Value<DateTime>? endDate,
    Value<DateTime>? loadedAt,
  }) {
    return LoadedRangesTableCompanion(
      id: id ?? this.id,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      loadedAt: loadedAt ?? this.loadedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (loadedAt.present) {
      map['loaded_at'] = Variable<DateTime>(loadedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LoadedRangesTableCompanion(')
          ..write('id: $id, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('loadedAt: $loadedAt')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTableTable extends NotificationsTable
    with TableInfo<$NotificationsTableTable, LocalNotification> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recipientIdMeta = const VerificationMeta(
    'recipientId',
  );
  @override
  late final GeneratedColumn<int> recipientId = GeneratedColumn<int>(
    'recipient_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paramsMeta = const VerificationMeta('params');
  @override
  late final GeneratedColumn<String> params = GeneratedColumn<String>(
    'params',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
    'is_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<DateTime> readAt = GeneratedColumn<DateTime>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    recipientId,
    type,
    params,
    eventId,
    isRead,
    readAt,
    createdAt,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalNotification> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('recipient_id')) {
      context.handle(
        _recipientIdMeta,
        recipientId.isAcceptableOrUnknown(
          data['recipient_id']!,
          _recipientIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recipientIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('params')) {
      context.handle(
        _paramsMeta,
        params.isAcceptableOrUnknown(data['params']!, _paramsMeta),
      );
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    }
    if (data.containsKey('is_read')) {
      context.handle(
        _isReadMeta,
        isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta),
      );
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalNotification map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalNotification(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      recipientId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recipient_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      params: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}params'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      ),
      isRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_read'],
      )!,
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $NotificationsTableTable createAlias(String alias) {
    return $NotificationsTableTable(attachedDatabase, alias);
  }
}

class LocalNotification extends DataClass
    implements Insertable<LocalNotification> {
  final int id;
  final int recipientId;
  final String type;
  final String params;
  final int? eventId;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;
  final int version;
  final DateTime? updatedAt;
  const LocalNotification({
    required this.id,
    required this.recipientId,
    required this.type,
    required this.params,
    this.eventId,
    required this.isRead,
    this.readAt,
    required this.createdAt,
    required this.version,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['recipient_id'] = Variable<int>(recipientId);
    map['type'] = Variable<String>(type);
    map['params'] = Variable<String>(params);
    if (!nullToAbsent || eventId != null) {
      map['event_id'] = Variable<int>(eventId);
    }
    map['is_read'] = Variable<bool>(isRead);
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<DateTime>(readAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  NotificationsTableCompanion toCompanion(bool nullToAbsent) {
    return NotificationsTableCompanion(
      id: Value(id),
      recipientId: Value(recipientId),
      type: Value(type),
      params: Value(params),
      eventId: eventId == null && nullToAbsent
          ? const Value.absent()
          : Value(eventId),
      isRead: Value(isRead),
      readAt: readAt == null && nullToAbsent
          ? const Value.absent()
          : Value(readAt),
      createdAt: Value(createdAt),
      version: Value(version),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalNotification.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalNotification(
      id: serializer.fromJson<int>(json['id']),
      recipientId: serializer.fromJson<int>(json['recipientId']),
      type: serializer.fromJson<String>(json['type']),
      params: serializer.fromJson<String>(json['params']),
      eventId: serializer.fromJson<int?>(json['eventId']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      readAt: serializer.fromJson<DateTime?>(json['readAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'recipientId': serializer.toJson<int>(recipientId),
      'type': serializer.toJson<String>(type),
      'params': serializer.toJson<String>(params),
      'eventId': serializer.toJson<int?>(eventId),
      'isRead': serializer.toJson<bool>(isRead),
      'readAt': serializer.toJson<DateTime?>(readAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalNotification copyWith({
    int? id,
    int? recipientId,
    String? type,
    String? params,
    Value<int?> eventId = const Value.absent(),
    bool? isRead,
    Value<DateTime?> readAt = const Value.absent(),
    DateTime? createdAt,
    int? version,
    Value<DateTime?> updatedAt = const Value.absent(),
  }) => LocalNotification(
    id: id ?? this.id,
    recipientId: recipientId ?? this.recipientId,
    type: type ?? this.type,
    params: params ?? this.params,
    eventId: eventId.present ? eventId.value : this.eventId,
    isRead: isRead ?? this.isRead,
    readAt: readAt.present ? readAt.value : this.readAt,
    createdAt: createdAt ?? this.createdAt,
    version: version ?? this.version,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  LocalNotification copyWithCompanion(NotificationsTableCompanion data) {
    return LocalNotification(
      id: data.id.present ? data.id.value : this.id,
      recipientId: data.recipientId.present
          ? data.recipientId.value
          : this.recipientId,
      type: data.type.present ? data.type.value : this.type,
      params: data.params.present ? data.params.value : this.params,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotification(')
          ..write('id: $id, ')
          ..write('recipientId: $recipientId, ')
          ..write('type: $type, ')
          ..write('params: $params, ')
          ..write('eventId: $eventId, ')
          ..write('isRead: $isRead, ')
          ..write('readAt: $readAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    recipientId,
    type,
    params,
    eventId,
    isRead,
    readAt,
    createdAt,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalNotification &&
          other.id == this.id &&
          other.recipientId == this.recipientId &&
          other.type == this.type &&
          other.params == this.params &&
          other.eventId == this.eventId &&
          other.isRead == this.isRead &&
          other.readAt == this.readAt &&
          other.createdAt == this.createdAt &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class NotificationsTableCompanion extends UpdateCompanion<LocalNotification> {
  final Value<int> id;
  final Value<int> recipientId;
  final Value<String> type;
  final Value<String> params;
  final Value<int?> eventId;
  final Value<bool> isRead;
  final Value<DateTime?> readAt;
  final Value<DateTime> createdAt;
  final Value<int> version;
  final Value<DateTime?> updatedAt;
  const NotificationsTableCompanion({
    this.id = const Value.absent(),
    this.recipientId = const Value.absent(),
    this.type = const Value.absent(),
    this.params = const Value.absent(),
    this.eventId = const Value.absent(),
    this.isRead = const Value.absent(),
    this.readAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  NotificationsTableCompanion.insert({
    this.id = const Value.absent(),
    required int recipientId,
    required String type,
    this.params = const Value.absent(),
    this.eventId = const Value.absent(),
    this.isRead = const Value.absent(),
    this.readAt = const Value.absent(),
    required DateTime createdAt,
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : recipientId = Value(recipientId),
       type = Value(type),
       createdAt = Value(createdAt);
  static Insertable<LocalNotification> custom({
    Expression<int>? id,
    Expression<int>? recipientId,
    Expression<String>? type,
    Expression<String>? params,
    Expression<int>? eventId,
    Expression<bool>? isRead,
    Expression<DateTime>? readAt,
    Expression<DateTime>? createdAt,
    Expression<int>? version,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (recipientId != null) 'recipient_id': recipientId,
      if (type != null) 'type': type,
      if (params != null) 'params': params,
      if (eventId != null) 'event_id': eventId,
      if (isRead != null) 'is_read': isRead,
      if (readAt != null) 'read_at': readAt,
      if (createdAt != null) 'created_at': createdAt,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  NotificationsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? recipientId,
    Value<String>? type,
    Value<String>? params,
    Value<int?>? eventId,
    Value<bool>? isRead,
    Value<DateTime?>? readAt,
    Value<DateTime>? createdAt,
    Value<int>? version,
    Value<DateTime?>? updatedAt,
  }) {
    return NotificationsTableCompanion(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      type: type ?? this.type,
      params: params ?? this.params,
      eventId: eventId ?? this.eventId,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (recipientId.present) {
      map['recipient_id'] = Variable<int>(recipientId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (params.present) {
      map['params'] = Variable<String>(params.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<DateTime>(readAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsTableCompanion(')
          ..write('id: $id, ')
          ..write('recipientId: $recipientId, ')
          ..write('type: $type, ')
          ..write('params: $params, ')
          ..write('eventId: $eventId, ')
          ..write('isRead: $isRead, ')
          ..write('readAt: $readAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $EventDraftsTableTable extends EventDraftsTable
    with TableInfo<$EventDraftsTableTable, LocalEventDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventDraftsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _currentStepMeta = const VerificationMeta(
    'currentStep',
  );
  @override
  late final GeneratedColumn<int> currentStep = GeneratedColumn<int>(
    'current_step',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tenantSlugMeta = const VerificationMeta(
    'tenantSlug',
  );
  @override
  late final GeneratedColumn<String> tenantSlug = GeneratedColumn<String>(
    'tenant_slug',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceContextMeta = const VerificationMeta(
    'sourceContext',
  );
  @override
  late final GeneratedColumn<String> sourceContext = GeneratedColumn<String>(
    'source_context',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    draftId,
    payloadJson,
    currentStep,
    createdAt,
    updatedAt,
    tenantSlug,
    sourceContext,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'event_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalEventDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    }
    if (data.containsKey('current_step')) {
      context.handle(
        _currentStepMeta,
        currentStep.isAcceptableOrUnknown(
          data['current_step']!,
          _currentStepMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('tenant_slug')) {
      context.handle(
        _tenantSlugMeta,
        tenantSlug.isAcceptableOrUnknown(data['tenant_slug']!, _tenantSlugMeta),
      );
    } else if (isInserting) {
      context.missing(_tenantSlugMeta);
    }
    if (data.containsKey('source_context')) {
      context.handle(
        _sourceContextMeta,
        sourceContext.isAcceptableOrUnknown(
          data['source_context']!,
          _sourceContextMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {draftId};
  @override
  LocalEventDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalEventDraft(
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      currentStep: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_step'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      tenantSlug: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tenant_slug'],
      )!,
      sourceContext: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_context'],
      ),
    );
  }

  @override
  $EventDraftsTableTable createAlias(String alias) {
    return $EventDraftsTableTable(attachedDatabase, alias);
  }
}

class LocalEventDraft extends DataClass implements Insertable<LocalEventDraft> {
  final String draftId;
  final String payloadJson;
  final int currentStep;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String tenantSlug;
  final String? sourceContext;
  const LocalEventDraft({
    required this.draftId,
    required this.payloadJson,
    required this.currentStep,
    required this.createdAt,
    required this.updatedAt,
    required this.tenantSlug,
    this.sourceContext,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['draft_id'] = Variable<String>(draftId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['current_step'] = Variable<int>(currentStep);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['tenant_slug'] = Variable<String>(tenantSlug);
    if (!nullToAbsent || sourceContext != null) {
      map['source_context'] = Variable<String>(sourceContext);
    }
    return map;
  }

  EventDraftsTableCompanion toCompanion(bool nullToAbsent) {
    return EventDraftsTableCompanion(
      draftId: Value(draftId),
      payloadJson: Value(payloadJson),
      currentStep: Value(currentStep),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      tenantSlug: Value(tenantSlug),
      sourceContext: sourceContext == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceContext),
    );
  }

  factory LocalEventDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalEventDraft(
      draftId: serializer.fromJson<String>(json['draftId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      currentStep: serializer.fromJson<int>(json['currentStep']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      tenantSlug: serializer.fromJson<String>(json['tenantSlug']),
      sourceContext: serializer.fromJson<String?>(json['sourceContext']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'draftId': serializer.toJson<String>(draftId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'currentStep': serializer.toJson<int>(currentStep),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'tenantSlug': serializer.toJson<String>(tenantSlug),
      'sourceContext': serializer.toJson<String?>(sourceContext),
    };
  }

  LocalEventDraft copyWith({
    String? draftId,
    String? payloadJson,
    int? currentStep,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? tenantSlug,
    Value<String?> sourceContext = const Value.absent(),
  }) => LocalEventDraft(
    draftId: draftId ?? this.draftId,
    payloadJson: payloadJson ?? this.payloadJson,
    currentStep: currentStep ?? this.currentStep,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    tenantSlug: tenantSlug ?? this.tenantSlug,
    sourceContext: sourceContext.present
        ? sourceContext.value
        : this.sourceContext,
  );
  LocalEventDraft copyWithCompanion(EventDraftsTableCompanion data) {
    return LocalEventDraft(
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      currentStep: data.currentStep.present
          ? data.currentStep.value
          : this.currentStep,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      tenantSlug: data.tenantSlug.present
          ? data.tenantSlug.value
          : this.tenantSlug,
      sourceContext: data.sourceContext.present
          ? data.sourceContext.value
          : this.sourceContext,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalEventDraft(')
          ..write('draftId: $draftId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('currentStep: $currentStep, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('tenantSlug: $tenantSlug, ')
          ..write('sourceContext: $sourceContext')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    draftId,
    payloadJson,
    currentStep,
    createdAt,
    updatedAt,
    tenantSlug,
    sourceContext,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalEventDraft &&
          other.draftId == this.draftId &&
          other.payloadJson == this.payloadJson &&
          other.currentStep == this.currentStep &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.tenantSlug == this.tenantSlug &&
          other.sourceContext == this.sourceContext);
}

class EventDraftsTableCompanion extends UpdateCompanion<LocalEventDraft> {
  final Value<String> draftId;
  final Value<String> payloadJson;
  final Value<int> currentStep;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String> tenantSlug;
  final Value<String?> sourceContext;
  final Value<int> rowid;
  const EventDraftsTableCompanion({
    this.draftId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.currentStep = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.tenantSlug = const Value.absent(),
    this.sourceContext = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventDraftsTableCompanion.insert({
    required String draftId,
    this.payloadJson = const Value.absent(),
    this.currentStep = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    required String tenantSlug,
    this.sourceContext = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : draftId = Value(draftId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       tenantSlug = Value(tenantSlug);
  static Insertable<LocalEventDraft> custom({
    Expression<String>? draftId,
    Expression<String>? payloadJson,
    Expression<int>? currentStep,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? tenantSlug,
    Expression<String>? sourceContext,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (draftId != null) 'draft_id': draftId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (currentStep != null) 'current_step': currentStep,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (tenantSlug != null) 'tenant_slug': tenantSlug,
      if (sourceContext != null) 'source_context': sourceContext,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventDraftsTableCompanion copyWith({
    Value<String>? draftId,
    Value<String>? payloadJson,
    Value<int>? currentStep,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String>? tenantSlug,
    Value<String?>? sourceContext,
    Value<int>? rowid,
  }) {
    return EventDraftsTableCompanion(
      draftId: draftId ?? this.draftId,
      payloadJson: payloadJson ?? this.payloadJson,
      currentStep: currentStep ?? this.currentStep,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tenantSlug: tenantSlug ?? this.tenantSlug,
      sourceContext: sourceContext ?? this.sourceContext,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (currentStep.present) {
      map['current_step'] = Variable<int>(currentStep.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (tenantSlug.present) {
      map['tenant_slug'] = Variable<String>(tenantSlug.value);
    }
    if (sourceContext.present) {
      map['source_context'] = Variable<String>(sourceContext.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventDraftsTableCompanion(')
          ..write('draftId: $draftId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('currentStep: $currentStep, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('tenantSlug: $tenantSlug, ')
          ..write('sourceContext: $sourceContext, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $VenuesTableTable venuesTable = $VenuesTableTable(this);
  late final $EventsTableTable eventsTable = $EventsTableTable(this);
  late final $TablesTableTable tablesTable = $TablesTableTable(this);
  late final $DirectoryGuestsTableTable directoryGuestsTable =
      $DirectoryGuestsTableTable(this);
  late final $GuestGroupsTableTable guestGroupsTable = $GuestGroupsTableTable(
    this,
  );
  late final $GuestGroupMembershipsTableTable guestGroupMembershipsTable =
      $GuestGroupMembershipsTableTable(this);
  late final $EventGuestsTableTable eventGuestsTable = $EventGuestsTableTable(
    this,
  );
  late final $TasksTableTable tasksTable = $TasksTableTable(this);
  late final $StaffShiftsTableTable staffShiftsTable = $StaffShiftsTableTable(
    this,
  );
  late final $StaffTableTable staffTable = $StaffTableTable(this);
  late final $MyEventAssignmentsTableTable myEventAssignmentsTable =
      $MyEventAssignmentsTableTable(this);
  late final $EventHostsTableTable eventHostsTable = $EventHostsTableTable(
    this,
  );
  late final $EventPassesTableTable eventPassesTable = $EventPassesTableTable(
    this,
  );
  late final $CheckInLogsTableTable checkInLogsTable = $CheckInLogsTableTable(
    this,
  );
  late final $PendingScansTable pendingScans = $PendingScansTable(this);
  late final $PendingPassEntriesTable pendingPassEntries =
      $PendingPassEntriesTable(this);
  late final $SyncMetadataTableTable syncMetadataTable =
      $SyncMetadataTableTable(this);
  late final $OutboxMutationsTableTable outboxMutationsTable =
      $OutboxMutationsTableTable(this);
  late final $LoadedRangesTableTable loadedRangesTable =
      $LoadedRangesTableTable(this);
  late final $NotificationsTableTable notificationsTable =
      $NotificationsTableTable(this);
  late final $EventDraftsTableTable eventDraftsTable = $EventDraftsTableTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    venuesTable,
    eventsTable,
    tablesTable,
    directoryGuestsTable,
    guestGroupsTable,
    guestGroupMembershipsTable,
    eventGuestsTable,
    tasksTable,
    staffShiftsTable,
    staffTable,
    myEventAssignmentsTable,
    eventHostsTable,
    eventPassesTable,
    checkInLogsTable,
    pendingScans,
    pendingPassEntries,
    syncMetadataTable,
    outboxMutationsTable,
    loadedRangesTable,
    notificationsTable,
    eventDraftsTable,
  ];
}

typedef $$VenuesTableTableCreateCompanionBuilder =
    VenuesTableCompanion Function({
      Value<int> id,
      required String name,
      Value<String> description,
      Value<String> address,
      Value<String> city,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String> mapsUrl,
      Value<int?> capacity,
      Value<String> contactPhone,
      Value<bool> isActive,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$VenuesTableTableUpdateCompanionBuilder =
    VenuesTableCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> description,
      Value<String> address,
      Value<String> city,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String> mapsUrl,
      Value<int?> capacity,
      Value<String> contactPhone,
      Value<bool> isActive,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$VenuesTableTableFilterComposer
    extends Composer<_$AppDatabase, $VenuesTableTable> {
  $$VenuesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mapsUrl => $composableBuilder(
    column: $table.mapsUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capacity => $composableBuilder(
    column: $table.capacity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contactPhone => $composableBuilder(
    column: $table.contactPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VenuesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $VenuesTableTable> {
  $$VenuesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mapsUrl => $composableBuilder(
    column: $table.mapsUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capacity => $composableBuilder(
    column: $table.capacity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contactPhone => $composableBuilder(
    column: $table.contactPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VenuesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $VenuesTableTable> {
  $$VenuesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get mapsUrl =>
      $composableBuilder(column: $table.mapsUrl, builder: (column) => column);

  GeneratedColumn<int> get capacity =>
      $composableBuilder(column: $table.capacity, builder: (column) => column);

  GeneratedColumn<String> get contactPhone => $composableBuilder(
    column: $table.contactPhone,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$VenuesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VenuesTableTable,
          LocalVenue,
          $$VenuesTableTableFilterComposer,
          $$VenuesTableTableOrderingComposer,
          $$VenuesTableTableAnnotationComposer,
          $$VenuesTableTableCreateCompanionBuilder,
          $$VenuesTableTableUpdateCompanionBuilder,
          (
            LocalVenue,
            BaseReferences<_$AppDatabase, $VenuesTableTable, LocalVenue>,
          ),
          LocalVenue,
          PrefetchHooks Function()
        > {
  $$VenuesTableTableTableManager(_$AppDatabase db, $VenuesTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VenuesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VenuesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VenuesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String> mapsUrl = const Value.absent(),
                Value<int?> capacity = const Value.absent(),
                Value<String> contactPhone = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => VenuesTableCompanion(
                id: id,
                name: name,
                description: description,
                address: address,
                city: city,
                latitude: latitude,
                longitude: longitude,
                mapsUrl: mapsUrl,
                capacity: capacity,
                contactPhone: contactPhone,
                isActive: isActive,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> description = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String> mapsUrl = const Value.absent(),
                Value<int?> capacity = const Value.absent(),
                Value<String> contactPhone = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => VenuesTableCompanion.insert(
                id: id,
                name: name,
                description: description,
                address: address,
                city: city,
                latitude: latitude,
                longitude: longitude,
                mapsUrl: mapsUrl,
                capacity: capacity,
                contactPhone: contactPhone,
                isActive: isActive,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VenuesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VenuesTableTable,
      LocalVenue,
      $$VenuesTableTableFilterComposer,
      $$VenuesTableTableOrderingComposer,
      $$VenuesTableTableAnnotationComposer,
      $$VenuesTableTableCreateCompanionBuilder,
      $$VenuesTableTableUpdateCompanionBuilder,
      (
        LocalVenue,
        BaseReferences<_$AppDatabase, $VenuesTableTable, LocalVenue>,
      ),
      LocalVenue,
      PrefetchHooks Function()
    >;
typedef $$EventsTableTableCreateCompanionBuilder =
    EventsTableCompanion Function({
      Value<int> id,
      Value<int?> organizerId,
      required String title,
      Value<String> description,
      required DateTime date,
      Value<DateTime?> endsAt,
      Value<int> expectedGuests,
      Value<bool> detailsChangedAfterInvite,
      Value<DateTime?> cancelledAt,
      Value<String> cancelReason,
      Value<int?> venueId,
      Value<String> venueName,
      Value<String> venueAddress,
      Value<bool> isActive,
      Value<String> status,
      Value<String> accessMode,
      Value<String> invitationConfigJson,
      Value<int> totalGuests,
      Value<int> confirmedGuests,
      Value<int> declinedGuests,
      Value<int> pendingGuests,
      Value<int> checkedInGuests,
      Value<int> confirmedPeople,
      Value<int?> createdById,
      Value<bool> isSupervised,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$EventsTableTableUpdateCompanionBuilder =
    EventsTableCompanion Function({
      Value<int> id,
      Value<int?> organizerId,
      Value<String> title,
      Value<String> description,
      Value<DateTime> date,
      Value<DateTime?> endsAt,
      Value<int> expectedGuests,
      Value<bool> detailsChangedAfterInvite,
      Value<DateTime?> cancelledAt,
      Value<String> cancelReason,
      Value<int?> venueId,
      Value<String> venueName,
      Value<String> venueAddress,
      Value<bool> isActive,
      Value<String> status,
      Value<String> accessMode,
      Value<String> invitationConfigJson,
      Value<int> totalGuests,
      Value<int> confirmedGuests,
      Value<int> declinedGuests,
      Value<int> pendingGuests,
      Value<int> checkedInGuests,
      Value<int> confirmedPeople,
      Value<int?> createdById,
      Value<bool> isSupervised,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$EventsTableTableFilterComposer
    extends Composer<_$AppDatabase, $EventsTableTable> {
  $$EventsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get organizerId => $composableBuilder(
    column: $table.organizerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedGuests => $composableBuilder(
    column: $table.expectedGuests,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get detailsChangedAfterInvite => $composableBuilder(
    column: $table.detailsChangedAfterInvite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cancelledAt => $composableBuilder(
    column: $table.cancelledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cancelReason => $composableBuilder(
    column: $table.cancelReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get venueId => $composableBuilder(
    column: $table.venueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get venueName => $composableBuilder(
    column: $table.venueName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get venueAddress => $composableBuilder(
    column: $table.venueAddress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accessMode => $composableBuilder(
    column: $table.accessMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get invitationConfigJson => $composableBuilder(
    column: $table.invitationConfigJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalGuests => $composableBuilder(
    column: $table.totalGuests,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confirmedGuests => $composableBuilder(
    column: $table.confirmedGuests,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get declinedGuests => $composableBuilder(
    column: $table.declinedGuests,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pendingGuests => $composableBuilder(
    column: $table.pendingGuests,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get checkedInGuests => $composableBuilder(
    column: $table.checkedInGuests,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confirmedPeople => $composableBuilder(
    column: $table.confirmedPeople,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdById => $composableBuilder(
    column: $table.createdById,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSupervised => $composableBuilder(
    column: $table.isSupervised,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EventsTableTable> {
  $$EventsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get organizerId => $composableBuilder(
    column: $table.organizerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedGuests => $composableBuilder(
    column: $table.expectedGuests,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get detailsChangedAfterInvite => $composableBuilder(
    column: $table.detailsChangedAfterInvite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cancelledAt => $composableBuilder(
    column: $table.cancelledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cancelReason => $composableBuilder(
    column: $table.cancelReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get venueId => $composableBuilder(
    column: $table.venueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get venueName => $composableBuilder(
    column: $table.venueName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get venueAddress => $composableBuilder(
    column: $table.venueAddress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accessMode => $composableBuilder(
    column: $table.accessMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get invitationConfigJson => $composableBuilder(
    column: $table.invitationConfigJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalGuests => $composableBuilder(
    column: $table.totalGuests,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confirmedGuests => $composableBuilder(
    column: $table.confirmedGuests,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get declinedGuests => $composableBuilder(
    column: $table.declinedGuests,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pendingGuests => $composableBuilder(
    column: $table.pendingGuests,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get checkedInGuests => $composableBuilder(
    column: $table.checkedInGuests,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confirmedPeople => $composableBuilder(
    column: $table.confirmedPeople,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdById => $composableBuilder(
    column: $table.createdById,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSupervised => $composableBuilder(
    column: $table.isSupervised,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventsTableTable> {
  $$EventsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get organizerId => $composableBuilder(
    column: $table.organizerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<DateTime> get endsAt =>
      $composableBuilder(column: $table.endsAt, builder: (column) => column);

  GeneratedColumn<int> get expectedGuests => $composableBuilder(
    column: $table.expectedGuests,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get detailsChangedAfterInvite => $composableBuilder(
    column: $table.detailsChangedAfterInvite,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cancelledAt => $composableBuilder(
    column: $table.cancelledAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cancelReason => $composableBuilder(
    column: $table.cancelReason,
    builder: (column) => column,
  );

  GeneratedColumn<int> get venueId =>
      $composableBuilder(column: $table.venueId, builder: (column) => column);

  GeneratedColumn<String> get venueName =>
      $composableBuilder(column: $table.venueName, builder: (column) => column);

  GeneratedColumn<String> get venueAddress => $composableBuilder(
    column: $table.venueAddress,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get accessMode => $composableBuilder(
    column: $table.accessMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get invitationConfigJson => $composableBuilder(
    column: $table.invitationConfigJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalGuests => $composableBuilder(
    column: $table.totalGuests,
    builder: (column) => column,
  );

  GeneratedColumn<int> get confirmedGuests => $composableBuilder(
    column: $table.confirmedGuests,
    builder: (column) => column,
  );

  GeneratedColumn<int> get declinedGuests => $composableBuilder(
    column: $table.declinedGuests,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pendingGuests => $composableBuilder(
    column: $table.pendingGuests,
    builder: (column) => column,
  );

  GeneratedColumn<int> get checkedInGuests => $composableBuilder(
    column: $table.checkedInGuests,
    builder: (column) => column,
  );

  GeneratedColumn<int> get confirmedPeople => $composableBuilder(
    column: $table.confirmedPeople,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdById => $composableBuilder(
    column: $table.createdById,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSupervised => $composableBuilder(
    column: $table.isSupervised,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EventsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventsTableTable,
          LocalEvent,
          $$EventsTableTableFilterComposer,
          $$EventsTableTableOrderingComposer,
          $$EventsTableTableAnnotationComposer,
          $$EventsTableTableCreateCompanionBuilder,
          $$EventsTableTableUpdateCompanionBuilder,
          (
            LocalEvent,
            BaseReferences<_$AppDatabase, $EventsTableTable, LocalEvent>,
          ),
          LocalEvent,
          PrefetchHooks Function()
        > {
  $$EventsTableTableTableManager(_$AppDatabase db, $EventsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> organizerId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<DateTime?> endsAt = const Value.absent(),
                Value<int> expectedGuests = const Value.absent(),
                Value<bool> detailsChangedAfterInvite = const Value.absent(),
                Value<DateTime?> cancelledAt = const Value.absent(),
                Value<String> cancelReason = const Value.absent(),
                Value<int?> venueId = const Value.absent(),
                Value<String> venueName = const Value.absent(),
                Value<String> venueAddress = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> accessMode = const Value.absent(),
                Value<String> invitationConfigJson = const Value.absent(),
                Value<int> totalGuests = const Value.absent(),
                Value<int> confirmedGuests = const Value.absent(),
                Value<int> declinedGuests = const Value.absent(),
                Value<int> pendingGuests = const Value.absent(),
                Value<int> checkedInGuests = const Value.absent(),
                Value<int> confirmedPeople = const Value.absent(),
                Value<int?> createdById = const Value.absent(),
                Value<bool> isSupervised = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventsTableCompanion(
                id: id,
                organizerId: organizerId,
                title: title,
                description: description,
                date: date,
                endsAt: endsAt,
                expectedGuests: expectedGuests,
                detailsChangedAfterInvite: detailsChangedAfterInvite,
                cancelledAt: cancelledAt,
                cancelReason: cancelReason,
                venueId: venueId,
                venueName: venueName,
                venueAddress: venueAddress,
                isActive: isActive,
                status: status,
                accessMode: accessMode,
                invitationConfigJson: invitationConfigJson,
                totalGuests: totalGuests,
                confirmedGuests: confirmedGuests,
                declinedGuests: declinedGuests,
                pendingGuests: pendingGuests,
                checkedInGuests: checkedInGuests,
                confirmedPeople: confirmedPeople,
                createdById: createdById,
                isSupervised: isSupervised,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> organizerId = const Value.absent(),
                required String title,
                Value<String> description = const Value.absent(),
                required DateTime date,
                Value<DateTime?> endsAt = const Value.absent(),
                Value<int> expectedGuests = const Value.absent(),
                Value<bool> detailsChangedAfterInvite = const Value.absent(),
                Value<DateTime?> cancelledAt = const Value.absent(),
                Value<String> cancelReason = const Value.absent(),
                Value<int?> venueId = const Value.absent(),
                Value<String> venueName = const Value.absent(),
                Value<String> venueAddress = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> accessMode = const Value.absent(),
                Value<String> invitationConfigJson = const Value.absent(),
                Value<int> totalGuests = const Value.absent(),
                Value<int> confirmedGuests = const Value.absent(),
                Value<int> declinedGuests = const Value.absent(),
                Value<int> pendingGuests = const Value.absent(),
                Value<int> checkedInGuests = const Value.absent(),
                Value<int> confirmedPeople = const Value.absent(),
                Value<int?> createdById = const Value.absent(),
                Value<bool> isSupervised = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventsTableCompanion.insert(
                id: id,
                organizerId: organizerId,
                title: title,
                description: description,
                date: date,
                endsAt: endsAt,
                expectedGuests: expectedGuests,
                detailsChangedAfterInvite: detailsChangedAfterInvite,
                cancelledAt: cancelledAt,
                cancelReason: cancelReason,
                venueId: venueId,
                venueName: venueName,
                venueAddress: venueAddress,
                isActive: isActive,
                status: status,
                accessMode: accessMode,
                invitationConfigJson: invitationConfigJson,
                totalGuests: totalGuests,
                confirmedGuests: confirmedGuests,
                declinedGuests: declinedGuests,
                pendingGuests: pendingGuests,
                checkedInGuests: checkedInGuests,
                confirmedPeople: confirmedPeople,
                createdById: createdById,
                isSupervised: isSupervised,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EventsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventsTableTable,
      LocalEvent,
      $$EventsTableTableFilterComposer,
      $$EventsTableTableOrderingComposer,
      $$EventsTableTableAnnotationComposer,
      $$EventsTableTableCreateCompanionBuilder,
      $$EventsTableTableUpdateCompanionBuilder,
      (
        LocalEvent,
        BaseReferences<_$AppDatabase, $EventsTableTable, LocalEvent>,
      ),
      LocalEvent,
      PrefetchHooks Function()
    >;
typedef $$TablesTableTableCreateCompanionBuilder =
    TablesTableCompanion Function({
      Value<int> id,
      required int eventId,
      required String tableNumber,
      Value<int> capacity,
      Value<int> seatedCount,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$TablesTableTableUpdateCompanionBuilder =
    TablesTableCompanion Function({
      Value<int> id,
      Value<int> eventId,
      Value<String> tableNumber,
      Value<int> capacity,
      Value<int> seatedCount,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$TablesTableTableFilterComposer
    extends Composer<_$AppDatabase, $TablesTableTable> {
  $$TablesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capacity => $composableBuilder(
    column: $table.capacity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seatedCount => $composableBuilder(
    column: $table.seatedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TablesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $TablesTableTable> {
  $$TablesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capacity => $composableBuilder(
    column: $table.capacity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seatedCount => $composableBuilder(
    column: $table.seatedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TablesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $TablesTableTable> {
  $$TablesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get capacity =>
      $composableBuilder(column: $table.capacity, builder: (column) => column);

  GeneratedColumn<int> get seatedCount => $composableBuilder(
    column: $table.seatedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TablesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TablesTableTable,
          LocalTable,
          $$TablesTableTableFilterComposer,
          $$TablesTableTableOrderingComposer,
          $$TablesTableTableAnnotationComposer,
          $$TablesTableTableCreateCompanionBuilder,
          $$TablesTableTableUpdateCompanionBuilder,
          (
            LocalTable,
            BaseReferences<_$AppDatabase, $TablesTableTable, LocalTable>,
          ),
          LocalTable,
          PrefetchHooks Function()
        > {
  $$TablesTableTableTableManager(_$AppDatabase db, $TablesTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TablesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TablesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TablesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<String> tableNumber = const Value.absent(),
                Value<int> capacity = const Value.absent(),
                Value<int> seatedCount = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => TablesTableCompanion(
                id: id,
                eventId: eventId,
                tableNumber: tableNumber,
                capacity: capacity,
                seatedCount: seatedCount,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int eventId,
                required String tableNumber,
                Value<int> capacity = const Value.absent(),
                Value<int> seatedCount = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => TablesTableCompanion.insert(
                id: id,
                eventId: eventId,
                tableNumber: tableNumber,
                capacity: capacity,
                seatedCount: seatedCount,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TablesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TablesTableTable,
      LocalTable,
      $$TablesTableTableFilterComposer,
      $$TablesTableTableOrderingComposer,
      $$TablesTableTableAnnotationComposer,
      $$TablesTableTableCreateCompanionBuilder,
      $$TablesTableTableUpdateCompanionBuilder,
      (
        LocalTable,
        BaseReferences<_$AppDatabase, $TablesTableTable, LocalTable>,
      ),
      LocalTable,
      PrefetchHooks Function()
    >;
typedef $$DirectoryGuestsTableTableCreateCompanionBuilder =
    DirectoryGuestsTableCompanion Function({
      Value<int> id,
      required String name,
      Value<String> phone,
      Value<int> defaultCompanions,
      Value<String> notes,
      Value<bool> doNotMessage,
      Value<bool> isActive,
      Value<String> groupIds,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$DirectoryGuestsTableTableUpdateCompanionBuilder =
    DirectoryGuestsTableCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> phone,
      Value<int> defaultCompanions,
      Value<String> notes,
      Value<bool> doNotMessage,
      Value<bool> isActive,
      Value<String> groupIds,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$DirectoryGuestsTableTableFilterComposer
    extends Composer<_$AppDatabase, $DirectoryGuestsTableTable> {
  $$DirectoryGuestsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultCompanions => $composableBuilder(
    column: $table.defaultCompanions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get doNotMessage => $composableBuilder(
    column: $table.doNotMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupIds => $composableBuilder(
    column: $table.groupIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DirectoryGuestsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DirectoryGuestsTableTable> {
  $$DirectoryGuestsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultCompanions => $composableBuilder(
    column: $table.defaultCompanions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get doNotMessage => $composableBuilder(
    column: $table.doNotMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupIds => $composableBuilder(
    column: $table.groupIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DirectoryGuestsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DirectoryGuestsTableTable> {
  $$DirectoryGuestsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<int> get defaultCompanions => $composableBuilder(
    column: $table.defaultCompanions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get doNotMessage => $composableBuilder(
    column: $table.doNotMessage,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get groupIds =>
      $composableBuilder(column: $table.groupIds, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DirectoryGuestsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DirectoryGuestsTableTable,
          LocalDirectoryGuest,
          $$DirectoryGuestsTableTableFilterComposer,
          $$DirectoryGuestsTableTableOrderingComposer,
          $$DirectoryGuestsTableTableAnnotationComposer,
          $$DirectoryGuestsTableTableCreateCompanionBuilder,
          $$DirectoryGuestsTableTableUpdateCompanionBuilder,
          (
            LocalDirectoryGuest,
            BaseReferences<
              _$AppDatabase,
              $DirectoryGuestsTableTable,
              LocalDirectoryGuest
            >,
          ),
          LocalDirectoryGuest,
          PrefetchHooks Function()
        > {
  $$DirectoryGuestsTableTableTableManager(
    _$AppDatabase db,
    $DirectoryGuestsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DirectoryGuestsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DirectoryGuestsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DirectoryGuestsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<int> defaultCompanions = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> doNotMessage = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> groupIds = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => DirectoryGuestsTableCompanion(
                id: id,
                name: name,
                phone: phone,
                defaultCompanions: defaultCompanions,
                notes: notes,
                doNotMessage: doNotMessage,
                isActive: isActive,
                groupIds: groupIds,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> phone = const Value.absent(),
                Value<int> defaultCompanions = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> doNotMessage = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> groupIds = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => DirectoryGuestsTableCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                defaultCompanions: defaultCompanions,
                notes: notes,
                doNotMessage: doNotMessage,
                isActive: isActive,
                groupIds: groupIds,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DirectoryGuestsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DirectoryGuestsTableTable,
      LocalDirectoryGuest,
      $$DirectoryGuestsTableTableFilterComposer,
      $$DirectoryGuestsTableTableOrderingComposer,
      $$DirectoryGuestsTableTableAnnotationComposer,
      $$DirectoryGuestsTableTableCreateCompanionBuilder,
      $$DirectoryGuestsTableTableUpdateCompanionBuilder,
      (
        LocalDirectoryGuest,
        BaseReferences<
          _$AppDatabase,
          $DirectoryGuestsTableTable,
          LocalDirectoryGuest
        >,
      ),
      LocalDirectoryGuest,
      PrefetchHooks Function()
    >;
typedef $$GuestGroupsTableTableCreateCompanionBuilder =
    GuestGroupsTableCompanion Function({
      Value<int> id,
      required String name,
      Value<String> color,
      Value<String> description,
      Value<int> memberCount,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$GuestGroupsTableTableUpdateCompanionBuilder =
    GuestGroupsTableCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> color,
      Value<String> description,
      Value<int> memberCount,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$GuestGroupsTableTableFilterComposer
    extends Composer<_$AppDatabase, $GuestGroupsTableTable> {
  $$GuestGroupsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get memberCount => $composableBuilder(
    column: $table.memberCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GuestGroupsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $GuestGroupsTableTable> {
  $$GuestGroupsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get memberCount => $composableBuilder(
    column: $table.memberCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GuestGroupsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $GuestGroupsTableTable> {
  $$GuestGroupsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get memberCount => $composableBuilder(
    column: $table.memberCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$GuestGroupsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GuestGroupsTableTable,
          LocalGuestGroup,
          $$GuestGroupsTableTableFilterComposer,
          $$GuestGroupsTableTableOrderingComposer,
          $$GuestGroupsTableTableAnnotationComposer,
          $$GuestGroupsTableTableCreateCompanionBuilder,
          $$GuestGroupsTableTableUpdateCompanionBuilder,
          (
            LocalGuestGroup,
            BaseReferences<
              _$AppDatabase,
              $GuestGroupsTableTable,
              LocalGuestGroup
            >,
          ),
          LocalGuestGroup,
          PrefetchHooks Function()
        > {
  $$GuestGroupsTableTableTableManager(
    _$AppDatabase db,
    $GuestGroupsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GuestGroupsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GuestGroupsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GuestGroupsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> memberCount = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => GuestGroupsTableCompanion(
                id: id,
                name: name,
                color: color,
                description: description,
                memberCount: memberCount,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> color = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> memberCount = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => GuestGroupsTableCompanion.insert(
                id: id,
                name: name,
                color: color,
                description: description,
                memberCount: memberCount,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GuestGroupsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GuestGroupsTableTable,
      LocalGuestGroup,
      $$GuestGroupsTableTableFilterComposer,
      $$GuestGroupsTableTableOrderingComposer,
      $$GuestGroupsTableTableAnnotationComposer,
      $$GuestGroupsTableTableCreateCompanionBuilder,
      $$GuestGroupsTableTableUpdateCompanionBuilder,
      (
        LocalGuestGroup,
        BaseReferences<_$AppDatabase, $GuestGroupsTableTable, LocalGuestGroup>,
      ),
      LocalGuestGroup,
      PrefetchHooks Function()
    >;
typedef $$GuestGroupMembershipsTableTableCreateCompanionBuilder =
    GuestGroupMembershipsTableCompanion Function({
      Value<int> id,
      required int guestId,
      required int groupId,
      Value<DateTime?> addedAt,
      Value<int> version,
    });
typedef $$GuestGroupMembershipsTableTableUpdateCompanionBuilder =
    GuestGroupMembershipsTableCompanion Function({
      Value<int> id,
      Value<int> guestId,
      Value<int> groupId,
      Value<DateTime?> addedAt,
      Value<int> version,
    });

class $$GuestGroupMembershipsTableTableFilterComposer
    extends Composer<_$AppDatabase, $GuestGroupMembershipsTableTable> {
  $$GuestGroupMembershipsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GuestGroupMembershipsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $GuestGroupMembershipsTableTable> {
  $$GuestGroupMembershipsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GuestGroupMembershipsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $GuestGroupMembershipsTableTable> {
  $$GuestGroupMembershipsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get guestId =>
      $composableBuilder(column: $table.guestId, builder: (column) => column);

  GeneratedColumn<int> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);
}

class $$GuestGroupMembershipsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GuestGroupMembershipsTableTable,
          LocalGuestGroupMembership,
          $$GuestGroupMembershipsTableTableFilterComposer,
          $$GuestGroupMembershipsTableTableOrderingComposer,
          $$GuestGroupMembershipsTableTableAnnotationComposer,
          $$GuestGroupMembershipsTableTableCreateCompanionBuilder,
          $$GuestGroupMembershipsTableTableUpdateCompanionBuilder,
          (
            LocalGuestGroupMembership,
            BaseReferences<
              _$AppDatabase,
              $GuestGroupMembershipsTableTable,
              LocalGuestGroupMembership
            >,
          ),
          LocalGuestGroupMembership,
          PrefetchHooks Function()
        > {
  $$GuestGroupMembershipsTableTableTableManager(
    _$AppDatabase db,
    $GuestGroupMembershipsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GuestGroupMembershipsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$GuestGroupMembershipsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$GuestGroupMembershipsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> guestId = const Value.absent(),
                Value<int> groupId = const Value.absent(),
                Value<DateTime?> addedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
              }) => GuestGroupMembershipsTableCompanion(
                id: id,
                guestId: guestId,
                groupId: groupId,
                addedAt: addedAt,
                version: version,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int guestId,
                required int groupId,
                Value<DateTime?> addedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
              }) => GuestGroupMembershipsTableCompanion.insert(
                id: id,
                guestId: guestId,
                groupId: groupId,
                addedAt: addedAt,
                version: version,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GuestGroupMembershipsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GuestGroupMembershipsTableTable,
      LocalGuestGroupMembership,
      $$GuestGroupMembershipsTableTableFilterComposer,
      $$GuestGroupMembershipsTableTableOrderingComposer,
      $$GuestGroupMembershipsTableTableAnnotationComposer,
      $$GuestGroupMembershipsTableTableCreateCompanionBuilder,
      $$GuestGroupMembershipsTableTableUpdateCompanionBuilder,
      (
        LocalGuestGroupMembership,
        BaseReferences<
          _$AppDatabase,
          $GuestGroupMembershipsTableTable,
          LocalGuestGroupMembership
        >,
      ),
      LocalGuestGroupMembership,
      PrefetchHooks Function()
    >;
typedef $$EventGuestsTableTableCreateCompanionBuilder =
    EventGuestsTableCompanion Function({
      Value<int> id,
      required int eventId,
      Value<int?> guestId,
      required String name,
      Value<String> phone,
      required String snapshotName,
      Value<String> snapshotPhone,
      Value<int> allowedCompanions,
      Value<int> confirmedCompanions,
      required String qrToken,
      Value<String> rsvpToken,
      Value<String> rsvpStatus,
      Value<DateTime?> rsvpSentAt,
      Value<DateTime?> rsvpRespondedAt,
      Value<String> whatsappStatus,
      Value<String> whatsappError,
      Value<DateTime?> whatsappSentAt,
      Value<DateTime?> whatsappDeliveredAt,
      Value<DateTime?> whatsappReadAt,
      Value<DateTime?> whatsappFailedAt,
      Value<String> rsvpSource,
      Value<bool> doNotMessage,
      Value<int?> tableId,
      Value<String?> tableNumber,
      Value<bool> isCheckedIn,
      Value<String> source,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$EventGuestsTableTableUpdateCompanionBuilder =
    EventGuestsTableCompanion Function({
      Value<int> id,
      Value<int> eventId,
      Value<int?> guestId,
      Value<String> name,
      Value<String> phone,
      Value<String> snapshotName,
      Value<String> snapshotPhone,
      Value<int> allowedCompanions,
      Value<int> confirmedCompanions,
      Value<String> qrToken,
      Value<String> rsvpToken,
      Value<String> rsvpStatus,
      Value<DateTime?> rsvpSentAt,
      Value<DateTime?> rsvpRespondedAt,
      Value<String> whatsappStatus,
      Value<String> whatsappError,
      Value<DateTime?> whatsappSentAt,
      Value<DateTime?> whatsappDeliveredAt,
      Value<DateTime?> whatsappReadAt,
      Value<DateTime?> whatsappFailedAt,
      Value<String> rsvpSource,
      Value<bool> doNotMessage,
      Value<int?> tableId,
      Value<String?> tableNumber,
      Value<bool> isCheckedIn,
      Value<String> source,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$EventGuestsTableTableFilterComposer
    extends Composer<_$AppDatabase, $EventGuestsTableTable> {
  $$EventGuestsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotName => $composableBuilder(
    column: $table.snapshotName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotPhone => $composableBuilder(
    column: $table.snapshotPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get allowedCompanions => $composableBuilder(
    column: $table.allowedCompanions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confirmedCompanions => $composableBuilder(
    column: $table.confirmedCompanions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qrToken => $composableBuilder(
    column: $table.qrToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rsvpToken => $composableBuilder(
    column: $table.rsvpToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rsvpStatus => $composableBuilder(
    column: $table.rsvpStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get rsvpSentAt => $composableBuilder(
    column: $table.rsvpSentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get rsvpRespondedAt => $composableBuilder(
    column: $table.rsvpRespondedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get whatsappStatus => $composableBuilder(
    column: $table.whatsappStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get whatsappError => $composableBuilder(
    column: $table.whatsappError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get whatsappSentAt => $composableBuilder(
    column: $table.whatsappSentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get whatsappDeliveredAt => $composableBuilder(
    column: $table.whatsappDeliveredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get whatsappReadAt => $composableBuilder(
    column: $table.whatsappReadAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get whatsappFailedAt => $composableBuilder(
    column: $table.whatsappFailedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rsvpSource => $composableBuilder(
    column: $table.rsvpSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get doNotMessage => $composableBuilder(
    column: $table.doNotMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tableId => $composableBuilder(
    column: $table.tableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCheckedIn => $composableBuilder(
    column: $table.isCheckedIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventGuestsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EventGuestsTableTable> {
  $$EventGuestsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotName => $composableBuilder(
    column: $table.snapshotName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotPhone => $composableBuilder(
    column: $table.snapshotPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get allowedCompanions => $composableBuilder(
    column: $table.allowedCompanions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confirmedCompanions => $composableBuilder(
    column: $table.confirmedCompanions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qrToken => $composableBuilder(
    column: $table.qrToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rsvpToken => $composableBuilder(
    column: $table.rsvpToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rsvpStatus => $composableBuilder(
    column: $table.rsvpStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get rsvpSentAt => $composableBuilder(
    column: $table.rsvpSentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get rsvpRespondedAt => $composableBuilder(
    column: $table.rsvpRespondedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get whatsappStatus => $composableBuilder(
    column: $table.whatsappStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get whatsappError => $composableBuilder(
    column: $table.whatsappError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get whatsappSentAt => $composableBuilder(
    column: $table.whatsappSentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get whatsappDeliveredAt => $composableBuilder(
    column: $table.whatsappDeliveredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get whatsappReadAt => $composableBuilder(
    column: $table.whatsappReadAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get whatsappFailedAt => $composableBuilder(
    column: $table.whatsappFailedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rsvpSource => $composableBuilder(
    column: $table.rsvpSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get doNotMessage => $composableBuilder(
    column: $table.doNotMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tableId => $composableBuilder(
    column: $table.tableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCheckedIn => $composableBuilder(
    column: $table.isCheckedIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventGuestsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventGuestsTableTable> {
  $$EventGuestsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<int> get guestId =>
      $composableBuilder(column: $table.guestId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get snapshotName => $composableBuilder(
    column: $table.snapshotName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotPhone => $composableBuilder(
    column: $table.snapshotPhone,
    builder: (column) => column,
  );

  GeneratedColumn<int> get allowedCompanions => $composableBuilder(
    column: $table.allowedCompanions,
    builder: (column) => column,
  );

  GeneratedColumn<int> get confirmedCompanions => $composableBuilder(
    column: $table.confirmedCompanions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get qrToken =>
      $composableBuilder(column: $table.qrToken, builder: (column) => column);

  GeneratedColumn<String> get rsvpToken =>
      $composableBuilder(column: $table.rsvpToken, builder: (column) => column);

  GeneratedColumn<String> get rsvpStatus => $composableBuilder(
    column: $table.rsvpStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get rsvpSentAt => $composableBuilder(
    column: $table.rsvpSentAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get rsvpRespondedAt => $composableBuilder(
    column: $table.rsvpRespondedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get whatsappStatus => $composableBuilder(
    column: $table.whatsappStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get whatsappError => $composableBuilder(
    column: $table.whatsappError,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get whatsappSentAt => $composableBuilder(
    column: $table.whatsappSentAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get whatsappDeliveredAt => $composableBuilder(
    column: $table.whatsappDeliveredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get whatsappReadAt => $composableBuilder(
    column: $table.whatsappReadAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get whatsappFailedAt => $composableBuilder(
    column: $table.whatsappFailedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rsvpSource => $composableBuilder(
    column: $table.rsvpSource,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get doNotMessage => $composableBuilder(
    column: $table.doNotMessage,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tableId =>
      $composableBuilder(column: $table.tableId, builder: (column) => column);

  GeneratedColumn<String> get tableNumber => $composableBuilder(
    column: $table.tableNumber,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isCheckedIn => $composableBuilder(
    column: $table.isCheckedIn,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EventGuestsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventGuestsTableTable,
          LocalEventGuest,
          $$EventGuestsTableTableFilterComposer,
          $$EventGuestsTableTableOrderingComposer,
          $$EventGuestsTableTableAnnotationComposer,
          $$EventGuestsTableTableCreateCompanionBuilder,
          $$EventGuestsTableTableUpdateCompanionBuilder,
          (
            LocalEventGuest,
            BaseReferences<
              _$AppDatabase,
              $EventGuestsTableTable,
              LocalEventGuest
            >,
          ),
          LocalEventGuest,
          PrefetchHooks Function()
        > {
  $$EventGuestsTableTableTableManager(
    _$AppDatabase db,
    $EventGuestsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventGuestsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventGuestsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventGuestsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<int?> guestId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> snapshotName = const Value.absent(),
                Value<String> snapshotPhone = const Value.absent(),
                Value<int> allowedCompanions = const Value.absent(),
                Value<int> confirmedCompanions = const Value.absent(),
                Value<String> qrToken = const Value.absent(),
                Value<String> rsvpToken = const Value.absent(),
                Value<String> rsvpStatus = const Value.absent(),
                Value<DateTime?> rsvpSentAt = const Value.absent(),
                Value<DateTime?> rsvpRespondedAt = const Value.absent(),
                Value<String> whatsappStatus = const Value.absent(),
                Value<String> whatsappError = const Value.absent(),
                Value<DateTime?> whatsappSentAt = const Value.absent(),
                Value<DateTime?> whatsappDeliveredAt = const Value.absent(),
                Value<DateTime?> whatsappReadAt = const Value.absent(),
                Value<DateTime?> whatsappFailedAt = const Value.absent(),
                Value<String> rsvpSource = const Value.absent(),
                Value<bool> doNotMessage = const Value.absent(),
                Value<int?> tableId = const Value.absent(),
                Value<String?> tableNumber = const Value.absent(),
                Value<bool> isCheckedIn = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventGuestsTableCompanion(
                id: id,
                eventId: eventId,
                guestId: guestId,
                name: name,
                phone: phone,
                snapshotName: snapshotName,
                snapshotPhone: snapshotPhone,
                allowedCompanions: allowedCompanions,
                confirmedCompanions: confirmedCompanions,
                qrToken: qrToken,
                rsvpToken: rsvpToken,
                rsvpStatus: rsvpStatus,
                rsvpSentAt: rsvpSentAt,
                rsvpRespondedAt: rsvpRespondedAt,
                whatsappStatus: whatsappStatus,
                whatsappError: whatsappError,
                whatsappSentAt: whatsappSentAt,
                whatsappDeliveredAt: whatsappDeliveredAt,
                whatsappReadAt: whatsappReadAt,
                whatsappFailedAt: whatsappFailedAt,
                rsvpSource: rsvpSource,
                doNotMessage: doNotMessage,
                tableId: tableId,
                tableNumber: tableNumber,
                isCheckedIn: isCheckedIn,
                source: source,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int eventId,
                Value<int?> guestId = const Value.absent(),
                required String name,
                Value<String> phone = const Value.absent(),
                required String snapshotName,
                Value<String> snapshotPhone = const Value.absent(),
                Value<int> allowedCompanions = const Value.absent(),
                Value<int> confirmedCompanions = const Value.absent(),
                required String qrToken,
                Value<String> rsvpToken = const Value.absent(),
                Value<String> rsvpStatus = const Value.absent(),
                Value<DateTime?> rsvpSentAt = const Value.absent(),
                Value<DateTime?> rsvpRespondedAt = const Value.absent(),
                Value<String> whatsappStatus = const Value.absent(),
                Value<String> whatsappError = const Value.absent(),
                Value<DateTime?> whatsappSentAt = const Value.absent(),
                Value<DateTime?> whatsappDeliveredAt = const Value.absent(),
                Value<DateTime?> whatsappReadAt = const Value.absent(),
                Value<DateTime?> whatsappFailedAt = const Value.absent(),
                Value<String> rsvpSource = const Value.absent(),
                Value<bool> doNotMessage = const Value.absent(),
                Value<int?> tableId = const Value.absent(),
                Value<String?> tableNumber = const Value.absent(),
                Value<bool> isCheckedIn = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventGuestsTableCompanion.insert(
                id: id,
                eventId: eventId,
                guestId: guestId,
                name: name,
                phone: phone,
                snapshotName: snapshotName,
                snapshotPhone: snapshotPhone,
                allowedCompanions: allowedCompanions,
                confirmedCompanions: confirmedCompanions,
                qrToken: qrToken,
                rsvpToken: rsvpToken,
                rsvpStatus: rsvpStatus,
                rsvpSentAt: rsvpSentAt,
                rsvpRespondedAt: rsvpRespondedAt,
                whatsappStatus: whatsappStatus,
                whatsappError: whatsappError,
                whatsappSentAt: whatsappSentAt,
                whatsappDeliveredAt: whatsappDeliveredAt,
                whatsappReadAt: whatsappReadAt,
                whatsappFailedAt: whatsappFailedAt,
                rsvpSource: rsvpSource,
                doNotMessage: doNotMessage,
                tableId: tableId,
                tableNumber: tableNumber,
                isCheckedIn: isCheckedIn,
                source: source,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EventGuestsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventGuestsTableTable,
      LocalEventGuest,
      $$EventGuestsTableTableFilterComposer,
      $$EventGuestsTableTableOrderingComposer,
      $$EventGuestsTableTableAnnotationComposer,
      $$EventGuestsTableTableCreateCompanionBuilder,
      $$EventGuestsTableTableUpdateCompanionBuilder,
      (
        LocalEventGuest,
        BaseReferences<_$AppDatabase, $EventGuestsTableTable, LocalEventGuest>,
      ),
      LocalEventGuest,
      PrefetchHooks Function()
    >;
typedef $$TasksTableTableCreateCompanionBuilder =
    TasksTableCompanion Function({
      Value<int> id,
      required int eventId,
      required String title,
      Value<String> description,
      Value<int?> assignedToId,
      Value<DateTime?> dueDate,
      Value<bool> isCompleted,
      Value<DateTime?> completedAt,
      Value<String> priority,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$TasksTableTableUpdateCompanionBuilder =
    TasksTableCompanion Function({
      Value<int> id,
      Value<int> eventId,
      Value<String> title,
      Value<String> description,
      Value<int?> assignedToId,
      Value<DateTime?> dueDate,
      Value<bool> isCompleted,
      Value<DateTime?> completedAt,
      Value<String> priority,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$TasksTableTableFilterComposer
    extends Composer<_$AppDatabase, $TasksTableTable> {
  $$TasksTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get assignedToId => $composableBuilder(
    column: $table.assignedToId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TasksTableTableOrderingComposer
    extends Composer<_$AppDatabase, $TasksTableTable> {
  $$TasksTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get assignedToId => $composableBuilder(
    column: $table.assignedToId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TasksTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $TasksTableTable> {
  $$TasksTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get assignedToId => $composableBuilder(
    column: $table.assignedToId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TasksTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TasksTableTable,
          LocalTask,
          $$TasksTableTableFilterComposer,
          $$TasksTableTableOrderingComposer,
          $$TasksTableTableAnnotationComposer,
          $$TasksTableTableCreateCompanionBuilder,
          $$TasksTableTableUpdateCompanionBuilder,
          (
            LocalTask,
            BaseReferences<_$AppDatabase, $TasksTableTable, LocalTask>,
          ),
          LocalTask,
          PrefetchHooks Function()
        > {
  $$TasksTableTableTableManager(_$AppDatabase db, $TasksTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TasksTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TasksTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TasksTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int?> assignedToId = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<bool> isCompleted = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => TasksTableCompanion(
                id: id,
                eventId: eventId,
                title: title,
                description: description,
                assignedToId: assignedToId,
                dueDate: dueDate,
                isCompleted: isCompleted,
                completedAt: completedAt,
                priority: priority,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int eventId,
                required String title,
                Value<String> description = const Value.absent(),
                Value<int?> assignedToId = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<bool> isCompleted = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => TasksTableCompanion.insert(
                id: id,
                eventId: eventId,
                title: title,
                description: description,
                assignedToId: assignedToId,
                dueDate: dueDate,
                isCompleted: isCompleted,
                completedAt: completedAt,
                priority: priority,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TasksTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TasksTableTable,
      LocalTask,
      $$TasksTableTableFilterComposer,
      $$TasksTableTableOrderingComposer,
      $$TasksTableTableAnnotationComposer,
      $$TasksTableTableCreateCompanionBuilder,
      $$TasksTableTableUpdateCompanionBuilder,
      (LocalTask, BaseReferences<_$AppDatabase, $TasksTableTable, LocalTask>),
      LocalTask,
      PrefetchHooks Function()
    >;
typedef $$StaffShiftsTableTableCreateCompanionBuilder =
    StaffShiftsTableCompanion Function({
      Value<int> id,
      required int eventId,
      required int staffId,
      Value<String> gateName,
      required DateTime startTime,
      required DateTime endTime,
      Value<String> instructions,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$StaffShiftsTableTableUpdateCompanionBuilder =
    StaffShiftsTableCompanion Function({
      Value<int> id,
      Value<int> eventId,
      Value<int> staffId,
      Value<String> gateName,
      Value<DateTime> startTime,
      Value<DateTime> endTime,
      Value<String> instructions,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$StaffShiftsTableTableFilterComposer
    extends Composer<_$AppDatabase, $StaffShiftsTableTable> {
  $$StaffShiftsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get staffId => $composableBuilder(
    column: $table.staffId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StaffShiftsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StaffShiftsTableTable> {
  $$StaffShiftsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get staffId => $composableBuilder(
    column: $table.staffId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StaffShiftsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StaffShiftsTableTable> {
  $$StaffShiftsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<int> get staffId =>
      $composableBuilder(column: $table.staffId, builder: (column) => column);

  GeneratedColumn<String> get gateName =>
      $composableBuilder(column: $table.gateName, builder: (column) => column);

  GeneratedColumn<DateTime> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<DateTime> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumn<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StaffShiftsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StaffShiftsTableTable,
          LocalStaffShift,
          $$StaffShiftsTableTableFilterComposer,
          $$StaffShiftsTableTableOrderingComposer,
          $$StaffShiftsTableTableAnnotationComposer,
          $$StaffShiftsTableTableCreateCompanionBuilder,
          $$StaffShiftsTableTableUpdateCompanionBuilder,
          (
            LocalStaffShift,
            BaseReferences<
              _$AppDatabase,
              $StaffShiftsTableTable,
              LocalStaffShift
            >,
          ),
          LocalStaffShift,
          PrefetchHooks Function()
        > {
  $$StaffShiftsTableTableTableManager(
    _$AppDatabase db,
    $StaffShiftsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StaffShiftsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StaffShiftsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StaffShiftsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<int> staffId = const Value.absent(),
                Value<String> gateName = const Value.absent(),
                Value<DateTime> startTime = const Value.absent(),
                Value<DateTime> endTime = const Value.absent(),
                Value<String> instructions = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => StaffShiftsTableCompanion(
                id: id,
                eventId: eventId,
                staffId: staffId,
                gateName: gateName,
                startTime: startTime,
                endTime: endTime,
                instructions: instructions,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int eventId,
                required int staffId,
                Value<String> gateName = const Value.absent(),
                required DateTime startTime,
                required DateTime endTime,
                Value<String> instructions = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => StaffShiftsTableCompanion.insert(
                id: id,
                eventId: eventId,
                staffId: staffId,
                gateName: gateName,
                startTime: startTime,
                endTime: endTime,
                instructions: instructions,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StaffShiftsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StaffShiftsTableTable,
      LocalStaffShift,
      $$StaffShiftsTableTableFilterComposer,
      $$StaffShiftsTableTableOrderingComposer,
      $$StaffShiftsTableTableAnnotationComposer,
      $$StaffShiftsTableTableCreateCompanionBuilder,
      $$StaffShiftsTableTableUpdateCompanionBuilder,
      (
        LocalStaffShift,
        BaseReferences<_$AppDatabase, $StaffShiftsTableTable, LocalStaffShift>,
      ),
      LocalStaffShift,
      PrefetchHooks Function()
    >;
typedef $$StaffTableTableCreateCompanionBuilder =
    StaffTableCompanion Function({
      Value<int> id,
      Value<String> username,
      Value<String> email,
      required String fullName,
      Value<String> phoneNumber,
      Value<String> role,
      Value<bool> isActive,
      Value<String> status,
      Value<int> assignedEventsCount,
      Value<String> assignedEventIds,
      Value<DateTime?> invitedAt,
      Value<DateTime?> lastLogin,
      Value<DateTime?> disabledAt,
      Value<DateTime?> createdAt,
      Value<bool> mustChangePassword,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$StaffTableTableUpdateCompanionBuilder =
    StaffTableCompanion Function({
      Value<int> id,
      Value<String> username,
      Value<String> email,
      Value<String> fullName,
      Value<String> phoneNumber,
      Value<String> role,
      Value<bool> isActive,
      Value<String> status,
      Value<int> assignedEventsCount,
      Value<String> assignedEventIds,
      Value<DateTime?> invitedAt,
      Value<DateTime?> lastLogin,
      Value<DateTime?> disabledAt,
      Value<DateTime?> createdAt,
      Value<bool> mustChangePassword,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$StaffTableTableFilterComposer
    extends Composer<_$AppDatabase, $StaffTableTable> {
  $$StaffTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phoneNumber => $composableBuilder(
    column: $table.phoneNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get assignedEventsCount => $composableBuilder(
    column: $table.assignedEventsCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assignedEventIds => $composableBuilder(
    column: $table.assignedEventIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get invitedAt => $composableBuilder(
    column: $table.invitedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastLogin => $composableBuilder(
    column: $table.lastLogin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get disabledAt => $composableBuilder(
    column: $table.disabledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get mustChangePassword => $composableBuilder(
    column: $table.mustChangePassword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StaffTableTableOrderingComposer
    extends Composer<_$AppDatabase, $StaffTableTable> {
  $$StaffTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phoneNumber => $composableBuilder(
    column: $table.phoneNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get assignedEventsCount => $composableBuilder(
    column: $table.assignedEventsCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assignedEventIds => $composableBuilder(
    column: $table.assignedEventIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get invitedAt => $composableBuilder(
    column: $table.invitedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastLogin => $composableBuilder(
    column: $table.lastLogin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get disabledAt => $composableBuilder(
    column: $table.disabledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mustChangePassword => $composableBuilder(
    column: $table.mustChangePassword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StaffTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $StaffTableTable> {
  $$StaffTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get phoneNumber => $composableBuilder(
    column: $table.phoneNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get assignedEventsCount => $composableBuilder(
    column: $table.assignedEventsCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assignedEventIds => $composableBuilder(
    column: $table.assignedEventIds,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get invitedAt =>
      $composableBuilder(column: $table.invitedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastLogin =>
      $composableBuilder(column: $table.lastLogin, builder: (column) => column);

  GeneratedColumn<DateTime> get disabledAt => $composableBuilder(
    column: $table.disabledAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get mustChangePassword => $composableBuilder(
    column: $table.mustChangePassword,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$StaffTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StaffTableTable,
          LocalStaff,
          $$StaffTableTableFilterComposer,
          $$StaffTableTableOrderingComposer,
          $$StaffTableTableAnnotationComposer,
          $$StaffTableTableCreateCompanionBuilder,
          $$StaffTableTableUpdateCompanionBuilder,
          (
            LocalStaff,
            BaseReferences<_$AppDatabase, $StaffTableTable, LocalStaff>,
          ),
          LocalStaff,
          PrefetchHooks Function()
        > {
  $$StaffTableTableTableManager(_$AppDatabase db, $StaffTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StaffTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StaffTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StaffTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String> phoneNumber = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> assignedEventsCount = const Value.absent(),
                Value<String> assignedEventIds = const Value.absent(),
                Value<DateTime?> invitedAt = const Value.absent(),
                Value<DateTime?> lastLogin = const Value.absent(),
                Value<DateTime?> disabledAt = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<bool> mustChangePassword = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => StaffTableCompanion(
                id: id,
                username: username,
                email: email,
                fullName: fullName,
                phoneNumber: phoneNumber,
                role: role,
                isActive: isActive,
                status: status,
                assignedEventsCount: assignedEventsCount,
                assignedEventIds: assignedEventIds,
                invitedAt: invitedAt,
                lastLogin: lastLogin,
                disabledAt: disabledAt,
                createdAt: createdAt,
                mustChangePassword: mustChangePassword,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> email = const Value.absent(),
                required String fullName,
                Value<String> phoneNumber = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> assignedEventsCount = const Value.absent(),
                Value<String> assignedEventIds = const Value.absent(),
                Value<DateTime?> invitedAt = const Value.absent(),
                Value<DateTime?> lastLogin = const Value.absent(),
                Value<DateTime?> disabledAt = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<bool> mustChangePassword = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => StaffTableCompanion.insert(
                id: id,
                username: username,
                email: email,
                fullName: fullName,
                phoneNumber: phoneNumber,
                role: role,
                isActive: isActive,
                status: status,
                assignedEventsCount: assignedEventsCount,
                assignedEventIds: assignedEventIds,
                invitedAt: invitedAt,
                lastLogin: lastLogin,
                disabledAt: disabledAt,
                createdAt: createdAt,
                mustChangePassword: mustChangePassword,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StaffTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StaffTableTable,
      LocalStaff,
      $$StaffTableTableFilterComposer,
      $$StaffTableTableOrderingComposer,
      $$StaffTableTableAnnotationComposer,
      $$StaffTableTableCreateCompanionBuilder,
      $$StaffTableTableUpdateCompanionBuilder,
      (LocalStaff, BaseReferences<_$AppDatabase, $StaffTableTable, LocalStaff>),
      LocalStaff,
      PrefetchHooks Function()
    >;
typedef $$MyEventAssignmentsTableTableCreateCompanionBuilder =
    MyEventAssignmentsTableCompanion Function({
      Value<int> id,
      required int eventId,
      required int staffId,
      required String role,
      Value<String> capabilities,
      Value<String> gateName,
      Value<DateTime?> shiftStart,
      Value<DateTime?> shiftEnd,
      Value<String> instructions,
      Value<String> responseStatus,
      Value<String?> declineReasonCode,
      Value<String?> declineNote,
      Value<DateTime?> declinedAt,
      Value<DateTime?> respondedAt,
      Value<DateTime?> notifiedAt,
      Value<DateTime?> seenAt,
      Value<DateTime?> acceptedAt,
      Value<String> staffName,
      Value<String> staffPhone,
      Value<int?> replacedById,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$MyEventAssignmentsTableTableUpdateCompanionBuilder =
    MyEventAssignmentsTableCompanion Function({
      Value<int> id,
      Value<int> eventId,
      Value<int> staffId,
      Value<String> role,
      Value<String> capabilities,
      Value<String> gateName,
      Value<DateTime?> shiftStart,
      Value<DateTime?> shiftEnd,
      Value<String> instructions,
      Value<String> responseStatus,
      Value<String?> declineReasonCode,
      Value<String?> declineNote,
      Value<DateTime?> declinedAt,
      Value<DateTime?> respondedAt,
      Value<DateTime?> notifiedAt,
      Value<DateTime?> seenAt,
      Value<DateTime?> acceptedAt,
      Value<String> staffName,
      Value<String> staffPhone,
      Value<int?> replacedById,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$MyEventAssignmentsTableTableFilterComposer
    extends Composer<_$AppDatabase, $MyEventAssignmentsTableTable> {
  $$MyEventAssignmentsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get staffId => $composableBuilder(
    column: $table.staffId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get capabilities => $composableBuilder(
    column: $table.capabilities,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get shiftStart => $composableBuilder(
    column: $table.shiftStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get shiftEnd => $composableBuilder(
    column: $table.shiftEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get responseStatus => $composableBuilder(
    column: $table.responseStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get declineReasonCode => $composableBuilder(
    column: $table.declineReasonCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get declineNote => $composableBuilder(
    column: $table.declineNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get declinedAt => $composableBuilder(
    column: $table.declinedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get respondedAt => $composableBuilder(
    column: $table.respondedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get acceptedAt => $composableBuilder(
    column: $table.acceptedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get staffName => $composableBuilder(
    column: $table.staffName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get staffPhone => $composableBuilder(
    column: $table.staffPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get replacedById => $composableBuilder(
    column: $table.replacedById,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MyEventAssignmentsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MyEventAssignmentsTableTable> {
  $$MyEventAssignmentsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get staffId => $composableBuilder(
    column: $table.staffId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capabilities => $composableBuilder(
    column: $table.capabilities,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get shiftStart => $composableBuilder(
    column: $table.shiftStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get shiftEnd => $composableBuilder(
    column: $table.shiftEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get responseStatus => $composableBuilder(
    column: $table.responseStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get declineReasonCode => $composableBuilder(
    column: $table.declineReasonCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get declineNote => $composableBuilder(
    column: $table.declineNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get declinedAt => $composableBuilder(
    column: $table.declinedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get respondedAt => $composableBuilder(
    column: $table.respondedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get acceptedAt => $composableBuilder(
    column: $table.acceptedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get staffName => $composableBuilder(
    column: $table.staffName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get staffPhone => $composableBuilder(
    column: $table.staffPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get replacedById => $composableBuilder(
    column: $table.replacedById,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MyEventAssignmentsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MyEventAssignmentsTableTable> {
  $$MyEventAssignmentsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<int> get staffId =>
      $composableBuilder(column: $table.staffId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get capabilities => $composableBuilder(
    column: $table.capabilities,
    builder: (column) => column,
  );

  GeneratedColumn<String> get gateName =>
      $composableBuilder(column: $table.gateName, builder: (column) => column);

  GeneratedColumn<DateTime> get shiftStart => $composableBuilder(
    column: $table.shiftStart,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get shiftEnd =>
      $composableBuilder(column: $table.shiftEnd, builder: (column) => column);

  GeneratedColumn<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get responseStatus => $composableBuilder(
    column: $table.responseStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get declineReasonCode => $composableBuilder(
    column: $table.declineReasonCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get declineNote => $composableBuilder(
    column: $table.declineNote,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get declinedAt => $composableBuilder(
    column: $table.declinedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get respondedAt => $composableBuilder(
    column: $table.respondedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => column);

  GeneratedColumn<DateTime> get acceptedAt => $composableBuilder(
    column: $table.acceptedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get staffName =>
      $composableBuilder(column: $table.staffName, builder: (column) => column);

  GeneratedColumn<String> get staffPhone => $composableBuilder(
    column: $table.staffPhone,
    builder: (column) => column,
  );

  GeneratedColumn<int> get replacedById => $composableBuilder(
    column: $table.replacedById,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MyEventAssignmentsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MyEventAssignmentsTableTable,
          LocalEventAssignment,
          $$MyEventAssignmentsTableTableFilterComposer,
          $$MyEventAssignmentsTableTableOrderingComposer,
          $$MyEventAssignmentsTableTableAnnotationComposer,
          $$MyEventAssignmentsTableTableCreateCompanionBuilder,
          $$MyEventAssignmentsTableTableUpdateCompanionBuilder,
          (
            LocalEventAssignment,
            BaseReferences<
              _$AppDatabase,
              $MyEventAssignmentsTableTable,
              LocalEventAssignment
            >,
          ),
          LocalEventAssignment,
          PrefetchHooks Function()
        > {
  $$MyEventAssignmentsTableTableTableManager(
    _$AppDatabase db,
    $MyEventAssignmentsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MyEventAssignmentsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$MyEventAssignmentsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MyEventAssignmentsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<int> staffId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> capabilities = const Value.absent(),
                Value<String> gateName = const Value.absent(),
                Value<DateTime?> shiftStart = const Value.absent(),
                Value<DateTime?> shiftEnd = const Value.absent(),
                Value<String> instructions = const Value.absent(),
                Value<String> responseStatus = const Value.absent(),
                Value<String?> declineReasonCode = const Value.absent(),
                Value<String?> declineNote = const Value.absent(),
                Value<DateTime?> declinedAt = const Value.absent(),
                Value<DateTime?> respondedAt = const Value.absent(),
                Value<DateTime?> notifiedAt = const Value.absent(),
                Value<DateTime?> seenAt = const Value.absent(),
                Value<DateTime?> acceptedAt = const Value.absent(),
                Value<String> staffName = const Value.absent(),
                Value<String> staffPhone = const Value.absent(),
                Value<int?> replacedById = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => MyEventAssignmentsTableCompanion(
                id: id,
                eventId: eventId,
                staffId: staffId,
                role: role,
                capabilities: capabilities,
                gateName: gateName,
                shiftStart: shiftStart,
                shiftEnd: shiftEnd,
                instructions: instructions,
                responseStatus: responseStatus,
                declineReasonCode: declineReasonCode,
                declineNote: declineNote,
                declinedAt: declinedAt,
                respondedAt: respondedAt,
                notifiedAt: notifiedAt,
                seenAt: seenAt,
                acceptedAt: acceptedAt,
                staffName: staffName,
                staffPhone: staffPhone,
                replacedById: replacedById,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int eventId,
                required int staffId,
                required String role,
                Value<String> capabilities = const Value.absent(),
                Value<String> gateName = const Value.absent(),
                Value<DateTime?> shiftStart = const Value.absent(),
                Value<DateTime?> shiftEnd = const Value.absent(),
                Value<String> instructions = const Value.absent(),
                Value<String> responseStatus = const Value.absent(),
                Value<String?> declineReasonCode = const Value.absent(),
                Value<String?> declineNote = const Value.absent(),
                Value<DateTime?> declinedAt = const Value.absent(),
                Value<DateTime?> respondedAt = const Value.absent(),
                Value<DateTime?> notifiedAt = const Value.absent(),
                Value<DateTime?> seenAt = const Value.absent(),
                Value<DateTime?> acceptedAt = const Value.absent(),
                Value<String> staffName = const Value.absent(),
                Value<String> staffPhone = const Value.absent(),
                Value<int?> replacedById = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => MyEventAssignmentsTableCompanion.insert(
                id: id,
                eventId: eventId,
                staffId: staffId,
                role: role,
                capabilities: capabilities,
                gateName: gateName,
                shiftStart: shiftStart,
                shiftEnd: shiftEnd,
                instructions: instructions,
                responseStatus: responseStatus,
                declineReasonCode: declineReasonCode,
                declineNote: declineNote,
                declinedAt: declinedAt,
                respondedAt: respondedAt,
                notifiedAt: notifiedAt,
                seenAt: seenAt,
                acceptedAt: acceptedAt,
                staffName: staffName,
                staffPhone: staffPhone,
                replacedById: replacedById,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MyEventAssignmentsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MyEventAssignmentsTableTable,
      LocalEventAssignment,
      $$MyEventAssignmentsTableTableFilterComposer,
      $$MyEventAssignmentsTableTableOrderingComposer,
      $$MyEventAssignmentsTableTableAnnotationComposer,
      $$MyEventAssignmentsTableTableCreateCompanionBuilder,
      $$MyEventAssignmentsTableTableUpdateCompanionBuilder,
      (
        LocalEventAssignment,
        BaseReferences<
          _$AppDatabase,
          $MyEventAssignmentsTableTable,
          LocalEventAssignment
        >,
      ),
      LocalEventAssignment,
      PrefetchHooks Function()
    >;
typedef $$EventHostsTableTableCreateCompanionBuilder =
    EventHostsTableCompanion Function({
      Value<int> id,
      required int eventId,
      required String name,
      Value<String> phone,
      Value<String> notes,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$EventHostsTableTableUpdateCompanionBuilder =
    EventHostsTableCompanion Function({
      Value<int> id,
      Value<int> eventId,
      Value<String> name,
      Value<String> phone,
      Value<String> notes,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$EventHostsTableTableFilterComposer
    extends Composer<_$AppDatabase, $EventHostsTableTable> {
  $$EventHostsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventHostsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EventHostsTableTable> {
  $$EventHostsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventHostsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventHostsTableTable> {
  $$EventHostsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EventHostsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventHostsTableTable,
          LocalEventHost,
          $$EventHostsTableTableFilterComposer,
          $$EventHostsTableTableOrderingComposer,
          $$EventHostsTableTableAnnotationComposer,
          $$EventHostsTableTableCreateCompanionBuilder,
          $$EventHostsTableTableUpdateCompanionBuilder,
          (
            LocalEventHost,
            BaseReferences<
              _$AppDatabase,
              $EventHostsTableTable,
              LocalEventHost
            >,
          ),
          LocalEventHost,
          PrefetchHooks Function()
        > {
  $$EventHostsTableTableTableManager(
    _$AppDatabase db,
    $EventHostsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventHostsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventHostsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventHostsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventHostsTableCompanion(
                id: id,
                eventId: eventId,
                name: name,
                phone: phone,
                notes: notes,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int eventId,
                required String name,
                Value<String> phone = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventHostsTableCompanion.insert(
                id: id,
                eventId: eventId,
                name: name,
                phone: phone,
                notes: notes,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EventHostsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventHostsTableTable,
      LocalEventHost,
      $$EventHostsTableTableFilterComposer,
      $$EventHostsTableTableOrderingComposer,
      $$EventHostsTableTableAnnotationComposer,
      $$EventHostsTableTableCreateCompanionBuilder,
      $$EventHostsTableTableUpdateCompanionBuilder,
      (
        LocalEventHost,
        BaseReferences<_$AppDatabase, $EventHostsTableTable, LocalEventHost>,
      ),
      LocalEventHost,
      PrefetchHooks Function()
    >;
typedef $$EventPassesTableTableCreateCompanionBuilder =
    EventPassesTableCompanion Function({
      Value<int> id,
      required int eventId,
      Value<int?> hostId,
      required String token,
      Value<String?> previousToken,
      Value<String> label,
      Value<int?> quota,
      Value<DateTime?> validFrom,
      Value<DateTime?> validUntil,
      Value<DateTime?> revokedAt,
      Value<int> enteredCount,
      Value<DateTime?> cardSentAt,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$EventPassesTableTableUpdateCompanionBuilder =
    EventPassesTableCompanion Function({
      Value<int> id,
      Value<int> eventId,
      Value<int?> hostId,
      Value<String> token,
      Value<String?> previousToken,
      Value<String> label,
      Value<int?> quota,
      Value<DateTime?> validFrom,
      Value<DateTime?> validUntil,
      Value<DateTime?> revokedAt,
      Value<int> enteredCount,
      Value<DateTime?> cardSentAt,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$EventPassesTableTableFilterComposer
    extends Composer<_$AppDatabase, $EventPassesTableTable> {
  $$EventPassesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get token => $composableBuilder(
    column: $table.token,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousToken => $composableBuilder(
    column: $table.previousToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quota => $composableBuilder(
    column: $table.quota,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get validUntil => $composableBuilder(
    column: $table.validUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get enteredCount => $composableBuilder(
    column: $table.enteredCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cardSentAt => $composableBuilder(
    column: $table.cardSentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventPassesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EventPassesTableTable> {
  $$EventPassesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get token => $composableBuilder(
    column: $table.token,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousToken => $composableBuilder(
    column: $table.previousToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quota => $composableBuilder(
    column: $table.quota,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get validUntil => $composableBuilder(
    column: $table.validUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get enteredCount => $composableBuilder(
    column: $table.enteredCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cardSentAt => $composableBuilder(
    column: $table.cardSentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventPassesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventPassesTableTable> {
  $$EventPassesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<int> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get token =>
      $composableBuilder(column: $table.token, builder: (column) => column);

  GeneratedColumn<String> get previousToken => $composableBuilder(
    column: $table.previousToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get quota =>
      $composableBuilder(column: $table.quota, builder: (column) => column);

  GeneratedColumn<DateTime> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<DateTime> get validUntil => $composableBuilder(
    column: $table.validUntil,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get revokedAt =>
      $composableBuilder(column: $table.revokedAt, builder: (column) => column);

  GeneratedColumn<int> get enteredCount => $composableBuilder(
    column: $table.enteredCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cardSentAt => $composableBuilder(
    column: $table.cardSentAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EventPassesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventPassesTableTable,
          LocalEventPass,
          $$EventPassesTableTableFilterComposer,
          $$EventPassesTableTableOrderingComposer,
          $$EventPassesTableTableAnnotationComposer,
          $$EventPassesTableTableCreateCompanionBuilder,
          $$EventPassesTableTableUpdateCompanionBuilder,
          (
            LocalEventPass,
            BaseReferences<
              _$AppDatabase,
              $EventPassesTableTable,
              LocalEventPass
            >,
          ),
          LocalEventPass,
          PrefetchHooks Function()
        > {
  $$EventPassesTableTableTableManager(
    _$AppDatabase db,
    $EventPassesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventPassesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventPassesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventPassesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<int?> hostId = const Value.absent(),
                Value<String> token = const Value.absent(),
                Value<String?> previousToken = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int?> quota = const Value.absent(),
                Value<DateTime?> validFrom = const Value.absent(),
                Value<DateTime?> validUntil = const Value.absent(),
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<int> enteredCount = const Value.absent(),
                Value<DateTime?> cardSentAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventPassesTableCompanion(
                id: id,
                eventId: eventId,
                hostId: hostId,
                token: token,
                previousToken: previousToken,
                label: label,
                quota: quota,
                validFrom: validFrom,
                validUntil: validUntil,
                revokedAt: revokedAt,
                enteredCount: enteredCount,
                cardSentAt: cardSentAt,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int eventId,
                Value<int?> hostId = const Value.absent(),
                required String token,
                Value<String?> previousToken = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int?> quota = const Value.absent(),
                Value<DateTime?> validFrom = const Value.absent(),
                Value<DateTime?> validUntil = const Value.absent(),
                Value<DateTime?> revokedAt = const Value.absent(),
                Value<int> enteredCount = const Value.absent(),
                Value<DateTime?> cardSentAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => EventPassesTableCompanion.insert(
                id: id,
                eventId: eventId,
                hostId: hostId,
                token: token,
                previousToken: previousToken,
                label: label,
                quota: quota,
                validFrom: validFrom,
                validUntil: validUntil,
                revokedAt: revokedAt,
                enteredCount: enteredCount,
                cardSentAt: cardSentAt,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EventPassesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventPassesTableTable,
      LocalEventPass,
      $$EventPassesTableTableFilterComposer,
      $$EventPassesTableTableOrderingComposer,
      $$EventPassesTableTableAnnotationComposer,
      $$EventPassesTableTableCreateCompanionBuilder,
      $$EventPassesTableTableUpdateCompanionBuilder,
      (
        LocalEventPass,
        BaseReferences<_$AppDatabase, $EventPassesTableTable, LocalEventPass>,
      ),
      LocalEventPass,
      PrefetchHooks Function()
    >;
typedef $$CheckInLogsTableTableCreateCompanionBuilder =
    CheckInLogsTableCompanion Function({
      Value<int> id,
      Value<int?> guestId,
      Value<String> guestName,
      Value<int?> passId,
      Value<int> partySize,
      Value<String> source,
      Value<int?> staffId,
      Value<String> staffName,
      Value<int> companionsCount,
      Value<String> idempotencyKey,
      Value<DateTime?> scannedAt,
      Value<String> gateName,
      required DateTime timestamp,
    });
typedef $$CheckInLogsTableTableUpdateCompanionBuilder =
    CheckInLogsTableCompanion Function({
      Value<int> id,
      Value<int?> guestId,
      Value<String> guestName,
      Value<int?> passId,
      Value<int> partySize,
      Value<String> source,
      Value<int?> staffId,
      Value<String> staffName,
      Value<int> companionsCount,
      Value<String> idempotencyKey,
      Value<DateTime?> scannedAt,
      Value<String> gateName,
      Value<DateTime> timestamp,
    });

class $$CheckInLogsTableTableFilterComposer
    extends Composer<_$AppDatabase, $CheckInLogsTableTable> {
  $$CheckInLogsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guestName => $composableBuilder(
    column: $table.guestName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get passId => $composableBuilder(
    column: $table.passId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get partySize => $composableBuilder(
    column: $table.partySize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get staffId => $composableBuilder(
    column: $table.staffId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get staffName => $composableBuilder(
    column: $table.staffName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get companionsCount => $composableBuilder(
    column: $table.companionsCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckInLogsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckInLogsTableTable> {
  $$CheckInLogsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guestName => $composableBuilder(
    column: $table.guestName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get passId => $composableBuilder(
    column: $table.passId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get partySize => $composableBuilder(
    column: $table.partySize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get staffId => $composableBuilder(
    column: $table.staffId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get staffName => $composableBuilder(
    column: $table.staffName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get companionsCount => $composableBuilder(
    column: $table.companionsCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckInLogsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckInLogsTableTable> {
  $$CheckInLogsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get guestId =>
      $composableBuilder(column: $table.guestId, builder: (column) => column);

  GeneratedColumn<String> get guestName =>
      $composableBuilder(column: $table.guestName, builder: (column) => column);

  GeneratedColumn<int> get passId =>
      $composableBuilder(column: $table.passId, builder: (column) => column);

  GeneratedColumn<int> get partySize =>
      $composableBuilder(column: $table.partySize, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get staffId =>
      $composableBuilder(column: $table.staffId, builder: (column) => column);

  GeneratedColumn<String> get staffName =>
      $composableBuilder(column: $table.staffName, builder: (column) => column);

  GeneratedColumn<int> get companionsCount => $composableBuilder(
    column: $table.companionsCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scannedAt =>
      $composableBuilder(column: $table.scannedAt, builder: (column) => column);

  GeneratedColumn<String> get gateName =>
      $composableBuilder(column: $table.gateName, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);
}

class $$CheckInLogsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckInLogsTableTable,
          LocalCheckInLog,
          $$CheckInLogsTableTableFilterComposer,
          $$CheckInLogsTableTableOrderingComposer,
          $$CheckInLogsTableTableAnnotationComposer,
          $$CheckInLogsTableTableCreateCompanionBuilder,
          $$CheckInLogsTableTableUpdateCompanionBuilder,
          (
            LocalCheckInLog,
            BaseReferences<
              _$AppDatabase,
              $CheckInLogsTableTable,
              LocalCheckInLog
            >,
          ),
          LocalCheckInLog,
          PrefetchHooks Function()
        > {
  $$CheckInLogsTableTableTableManager(
    _$AppDatabase db,
    $CheckInLogsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckInLogsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckInLogsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckInLogsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> guestId = const Value.absent(),
                Value<String> guestName = const Value.absent(),
                Value<int?> passId = const Value.absent(),
                Value<int> partySize = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int?> staffId = const Value.absent(),
                Value<String> staffName = const Value.absent(),
                Value<int> companionsCount = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<DateTime?> scannedAt = const Value.absent(),
                Value<String> gateName = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
              }) => CheckInLogsTableCompanion(
                id: id,
                guestId: guestId,
                guestName: guestName,
                passId: passId,
                partySize: partySize,
                source: source,
                staffId: staffId,
                staffName: staffName,
                companionsCount: companionsCount,
                idempotencyKey: idempotencyKey,
                scannedAt: scannedAt,
                gateName: gateName,
                timestamp: timestamp,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> guestId = const Value.absent(),
                Value<String> guestName = const Value.absent(),
                Value<int?> passId = const Value.absent(),
                Value<int> partySize = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int?> staffId = const Value.absent(),
                Value<String> staffName = const Value.absent(),
                Value<int> companionsCount = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<DateTime?> scannedAt = const Value.absent(),
                Value<String> gateName = const Value.absent(),
                required DateTime timestamp,
              }) => CheckInLogsTableCompanion.insert(
                id: id,
                guestId: guestId,
                guestName: guestName,
                passId: passId,
                partySize: partySize,
                source: source,
                staffId: staffId,
                staffName: staffName,
                companionsCount: companionsCount,
                idempotencyKey: idempotencyKey,
                scannedAt: scannedAt,
                gateName: gateName,
                timestamp: timestamp,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckInLogsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckInLogsTableTable,
      LocalCheckInLog,
      $$CheckInLogsTableTableFilterComposer,
      $$CheckInLogsTableTableOrderingComposer,
      $$CheckInLogsTableTableAnnotationComposer,
      $$CheckInLogsTableTableCreateCompanionBuilder,
      $$CheckInLogsTableTableUpdateCompanionBuilder,
      (
        LocalCheckInLog,
        BaseReferences<_$AppDatabase, $CheckInLogsTableTable, LocalCheckInLog>,
      ),
      LocalCheckInLog,
      PrefetchHooks Function()
    >;
typedef $$PendingScansTableCreateCompanionBuilder =
    PendingScansCompanion Function({
      required String idempotencyKey,
      required int eventId,
      required String qrToken,
      Value<int> companionsCount,
      required DateTime scannedAt,
      Value<String> syncStatus,
      Value<String?> errorMessage,
      Value<int> rowid,
    });
typedef $$PendingScansTableUpdateCompanionBuilder =
    PendingScansCompanion Function({
      Value<String> idempotencyKey,
      Value<int> eventId,
      Value<String> qrToken,
      Value<int> companionsCount,
      Value<DateTime> scannedAt,
      Value<String> syncStatus,
      Value<String?> errorMessage,
      Value<int> rowid,
    });

class $$PendingScansTableFilterComposer
    extends Composer<_$AppDatabase, $PendingScansTable> {
  $$PendingScansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qrToken => $composableBuilder(
    column: $table.qrToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get companionsCount => $composableBuilder(
    column: $table.companionsCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingScansTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingScansTable> {
  $$PendingScansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qrToken => $composableBuilder(
    column: $table.qrToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get companionsCount => $composableBuilder(
    column: $table.companionsCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingScansTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingScansTable> {
  $$PendingScansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get qrToken =>
      $composableBuilder(column: $table.qrToken, builder: (column) => column);

  GeneratedColumn<int> get companionsCount => $composableBuilder(
    column: $table.companionsCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scannedAt =>
      $composableBuilder(column: $table.scannedAt, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );
}

class $$PendingScansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingScansTable,
          PendingScan,
          $$PendingScansTableFilterComposer,
          $$PendingScansTableOrderingComposer,
          $$PendingScansTableAnnotationComposer,
          $$PendingScansTableCreateCompanionBuilder,
          $$PendingScansTableUpdateCompanionBuilder,
          (
            PendingScan,
            BaseReferences<_$AppDatabase, $PendingScansTable, PendingScan>,
          ),
          PendingScan,
          PrefetchHooks Function()
        > {
  $$PendingScansTableTableManager(_$AppDatabase db, $PendingScansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingScansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingScansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingScansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> idempotencyKey = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<String> qrToken = const Value.absent(),
                Value<int> companionsCount = const Value.absent(),
                Value<DateTime> scannedAt = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingScansCompanion(
                idempotencyKey: idempotencyKey,
                eventId: eventId,
                qrToken: qrToken,
                companionsCount: companionsCount,
                scannedAt: scannedAt,
                syncStatus: syncStatus,
                errorMessage: errorMessage,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String idempotencyKey,
                required int eventId,
                required String qrToken,
                Value<int> companionsCount = const Value.absent(),
                required DateTime scannedAt,
                Value<String> syncStatus = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingScansCompanion.insert(
                idempotencyKey: idempotencyKey,
                eventId: eventId,
                qrToken: qrToken,
                companionsCount: companionsCount,
                scannedAt: scannedAt,
                syncStatus: syncStatus,
                errorMessage: errorMessage,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingScansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingScansTable,
      PendingScan,
      $$PendingScansTableFilterComposer,
      $$PendingScansTableOrderingComposer,
      $$PendingScansTableAnnotationComposer,
      $$PendingScansTableCreateCompanionBuilder,
      $$PendingScansTableUpdateCompanionBuilder,
      (
        PendingScan,
        BaseReferences<_$AppDatabase, $PendingScansTable, PendingScan>,
      ),
      PendingScan,
      PrefetchHooks Function()
    >;
typedef $$PendingPassEntriesTableCreateCompanionBuilder =
    PendingPassEntriesCompanion Function({
      required String idempotencyKey,
      required int eventId,
      required String passToken,
      Value<int> partySize,
      Value<String> source,
      required DateTime scannedAt,
      Value<String> gateName,
      Value<String> syncStatus,
      Value<String?> errorMessage,
      Value<int> rowid,
    });
typedef $$PendingPassEntriesTableUpdateCompanionBuilder =
    PendingPassEntriesCompanion Function({
      Value<String> idempotencyKey,
      Value<int> eventId,
      Value<String> passToken,
      Value<int> partySize,
      Value<String> source,
      Value<DateTime> scannedAt,
      Value<String> gateName,
      Value<String> syncStatus,
      Value<String?> errorMessage,
      Value<int> rowid,
    });

class $$PendingPassEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $PendingPassEntriesTable> {
  $$PendingPassEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passToken => $composableBuilder(
    column: $table.passToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get partySize => $composableBuilder(
    column: $table.partySize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingPassEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingPassEntriesTable> {
  $$PendingPassEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passToken => $composableBuilder(
    column: $table.passToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get partySize => $composableBuilder(
    column: $table.partySize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gateName => $composableBuilder(
    column: $table.gateName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingPassEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingPassEntriesTable> {
  $$PendingPassEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get passToken =>
      $composableBuilder(column: $table.passToken, builder: (column) => column);

  GeneratedColumn<int> get partySize =>
      $composableBuilder(column: $table.partySize, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get scannedAt =>
      $composableBuilder(column: $table.scannedAt, builder: (column) => column);

  GeneratedColumn<String> get gateName =>
      $composableBuilder(column: $table.gateName, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );
}

class $$PendingPassEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingPassEntriesTable,
          PendingPassEntry,
          $$PendingPassEntriesTableFilterComposer,
          $$PendingPassEntriesTableOrderingComposer,
          $$PendingPassEntriesTableAnnotationComposer,
          $$PendingPassEntriesTableCreateCompanionBuilder,
          $$PendingPassEntriesTableUpdateCompanionBuilder,
          (
            PendingPassEntry,
            BaseReferences<
              _$AppDatabase,
              $PendingPassEntriesTable,
              PendingPassEntry
            >,
          ),
          PendingPassEntry,
          PrefetchHooks Function()
        > {
  $$PendingPassEntriesTableTableManager(
    _$AppDatabase db,
    $PendingPassEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingPassEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingPassEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingPassEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> idempotencyKey = const Value.absent(),
                Value<int> eventId = const Value.absent(),
                Value<String> passToken = const Value.absent(),
                Value<int> partySize = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> scannedAt = const Value.absent(),
                Value<String> gateName = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPassEntriesCompanion(
                idempotencyKey: idempotencyKey,
                eventId: eventId,
                passToken: passToken,
                partySize: partySize,
                source: source,
                scannedAt: scannedAt,
                gateName: gateName,
                syncStatus: syncStatus,
                errorMessage: errorMessage,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String idempotencyKey,
                required int eventId,
                required String passToken,
                Value<int> partySize = const Value.absent(),
                Value<String> source = const Value.absent(),
                required DateTime scannedAt,
                Value<String> gateName = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPassEntriesCompanion.insert(
                idempotencyKey: idempotencyKey,
                eventId: eventId,
                passToken: passToken,
                partySize: partySize,
                source: source,
                scannedAt: scannedAt,
                gateName: gateName,
                syncStatus: syncStatus,
                errorMessage: errorMessage,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingPassEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingPassEntriesTable,
      PendingPassEntry,
      $$PendingPassEntriesTableFilterComposer,
      $$PendingPassEntriesTableOrderingComposer,
      $$PendingPassEntriesTableAnnotationComposer,
      $$PendingPassEntriesTableCreateCompanionBuilder,
      $$PendingPassEntriesTableUpdateCompanionBuilder,
      (
        PendingPassEntry,
        BaseReferences<
          _$AppDatabase,
          $PendingPassEntriesTable,
          PendingPassEntry
        >,
      ),
      PendingPassEntry,
      PrefetchHooks Function()
    >;
typedef $$SyncMetadataTableTableCreateCompanionBuilder =
    SyncMetadataTableCompanion Function({
      required String key,
      Value<BigInt> cursor,
      Value<String?> serverTime,
      Value<DateTime?> lastBootstrapAt,
      Value<DateTime?> lastSyncAt,
      Value<String> directoryMode,
      Value<int> directoryTotal,
      Value<int> rowid,
    });
typedef $$SyncMetadataTableTableUpdateCompanionBuilder =
    SyncMetadataTableCompanion Function({
      Value<String> key,
      Value<BigInt> cursor,
      Value<String?> serverTime,
      Value<DateTime?> lastBootstrapAt,
      Value<DateTime?> lastSyncAt,
      Value<String> directoryMode,
      Value<int> directoryTotal,
      Value<int> rowid,
    });

class $$SyncMetadataTableTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetadataTableTable> {
  $$SyncMetadataTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<BigInt> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverTime => $composableBuilder(
    column: $table.serverTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastBootstrapAt => $composableBuilder(
    column: $table.lastBootstrapAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get directoryMode => $composableBuilder(
    column: $table.directoryMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get directoryTotal => $composableBuilder(
    column: $table.directoryTotal,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncMetadataTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetadataTableTable> {
  $$SyncMetadataTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<BigInt> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverTime => $composableBuilder(
    column: $table.serverTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastBootstrapAt => $composableBuilder(
    column: $table.lastBootstrapAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get directoryMode => $composableBuilder(
    column: $table.directoryMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get directoryTotal => $composableBuilder(
    column: $table.directoryTotal,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncMetadataTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetadataTableTable> {
  $$SyncMetadataTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<BigInt> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);

  GeneratedColumn<String> get serverTime => $composableBuilder(
    column: $table.serverTime,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastBootstrapAt => $composableBuilder(
    column: $table.lastBootstrapAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get directoryMode => $composableBuilder(
    column: $table.directoryMode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get directoryTotal => $composableBuilder(
    column: $table.directoryTotal,
    builder: (column) => column,
  );
}

class $$SyncMetadataTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncMetadataTableTable,
          LocalSyncMetadata,
          $$SyncMetadataTableTableFilterComposer,
          $$SyncMetadataTableTableOrderingComposer,
          $$SyncMetadataTableTableAnnotationComposer,
          $$SyncMetadataTableTableCreateCompanionBuilder,
          $$SyncMetadataTableTableUpdateCompanionBuilder,
          (
            LocalSyncMetadata,
            BaseReferences<
              _$AppDatabase,
              $SyncMetadataTableTable,
              LocalSyncMetadata
            >,
          ),
          LocalSyncMetadata,
          PrefetchHooks Function()
        > {
  $$SyncMetadataTableTableTableManager(
    _$AppDatabase db,
    $SyncMetadataTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetadataTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetadataTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetadataTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<BigInt> cursor = const Value.absent(),
                Value<String?> serverTime = const Value.absent(),
                Value<DateTime?> lastBootstrapAt = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<String> directoryMode = const Value.absent(),
                Value<int> directoryTotal = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataTableCompanion(
                key: key,
                cursor: cursor,
                serverTime: serverTime,
                lastBootstrapAt: lastBootstrapAt,
                lastSyncAt: lastSyncAt,
                directoryMode: directoryMode,
                directoryTotal: directoryTotal,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                Value<BigInt> cursor = const Value.absent(),
                Value<String?> serverTime = const Value.absent(),
                Value<DateTime?> lastBootstrapAt = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<String> directoryMode = const Value.absent(),
                Value<int> directoryTotal = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataTableCompanion.insert(
                key: key,
                cursor: cursor,
                serverTime: serverTime,
                lastBootstrapAt: lastBootstrapAt,
                lastSyncAt: lastSyncAt,
                directoryMode: directoryMode,
                directoryTotal: directoryTotal,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetadataTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncMetadataTableTable,
      LocalSyncMetadata,
      $$SyncMetadataTableTableFilterComposer,
      $$SyncMetadataTableTableOrderingComposer,
      $$SyncMetadataTableTableAnnotationComposer,
      $$SyncMetadataTableTableCreateCompanionBuilder,
      $$SyncMetadataTableTableUpdateCompanionBuilder,
      (
        LocalSyncMetadata,
        BaseReferences<
          _$AppDatabase,
          $SyncMetadataTableTable,
          LocalSyncMetadata
        >,
      ),
      LocalSyncMetadata,
      PrefetchHooks Function()
    >;
typedef $$OutboxMutationsTableTableCreateCompanionBuilder =
    OutboxMutationsTableCompanion Function({
      Value<int> id,
      required String idempotencyKey,
      required String endpoint,
      required String httpMethod,
      Value<String> payloadJson,
      Value<int> expectedVersion,
      required DateTime createdAt,
      Value<int> attempts,
      Value<String> status,
      Value<String?> errorMessage,
    });
typedef $$OutboxMutationsTableTableUpdateCompanionBuilder =
    OutboxMutationsTableCompanion Function({
      Value<int> id,
      Value<String> idempotencyKey,
      Value<String> endpoint,
      Value<String> httpMethod,
      Value<String> payloadJson,
      Value<int> expectedVersion,
      Value<DateTime> createdAt,
      Value<int> attempts,
      Value<String> status,
      Value<String?> errorMessage,
    });

class $$OutboxMutationsTableTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxMutationsTableTable> {
  $$OutboxMutationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxMutationsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxMutationsTableTable> {
  $$OutboxMutationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxMutationsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxMutationsTableTable> {
  $$OutboxMutationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endpoint =>
      $composableBuilder(column: $table.endpoint, builder: (column) => column);

  GeneratedColumn<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );
}

class $$OutboxMutationsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxMutationsTableTable,
          LocalOutboxMutation,
          $$OutboxMutationsTableTableFilterComposer,
          $$OutboxMutationsTableTableOrderingComposer,
          $$OutboxMutationsTableTableAnnotationComposer,
          $$OutboxMutationsTableTableCreateCompanionBuilder,
          $$OutboxMutationsTableTableUpdateCompanionBuilder,
          (
            LocalOutboxMutation,
            BaseReferences<
              _$AppDatabase,
              $OutboxMutationsTableTable,
              LocalOutboxMutation
            >,
          ),
          LocalOutboxMutation,
          PrefetchHooks Function()
        > {
  $$OutboxMutationsTableTableTableManager(
    _$AppDatabase db,
    $OutboxMutationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxMutationsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxMutationsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OutboxMutationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> endpoint = const Value.absent(),
                Value<String> httpMethod = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> expectedVersion = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
              }) => OutboxMutationsTableCompanion(
                id: id,
                idempotencyKey: idempotencyKey,
                endpoint: endpoint,
                httpMethod: httpMethod,
                payloadJson: payloadJson,
                expectedVersion: expectedVersion,
                createdAt: createdAt,
                attempts: attempts,
                status: status,
                errorMessage: errorMessage,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String idempotencyKey,
                required String endpoint,
                required String httpMethod,
                Value<String> payloadJson = const Value.absent(),
                Value<int> expectedVersion = const Value.absent(),
                required DateTime createdAt,
                Value<int> attempts = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
              }) => OutboxMutationsTableCompanion.insert(
                id: id,
                idempotencyKey: idempotencyKey,
                endpoint: endpoint,
                httpMethod: httpMethod,
                payloadJson: payloadJson,
                expectedVersion: expectedVersion,
                createdAt: createdAt,
                attempts: attempts,
                status: status,
                errorMessage: errorMessage,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxMutationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxMutationsTableTable,
      LocalOutboxMutation,
      $$OutboxMutationsTableTableFilterComposer,
      $$OutboxMutationsTableTableOrderingComposer,
      $$OutboxMutationsTableTableAnnotationComposer,
      $$OutboxMutationsTableTableCreateCompanionBuilder,
      $$OutboxMutationsTableTableUpdateCompanionBuilder,
      (
        LocalOutboxMutation,
        BaseReferences<
          _$AppDatabase,
          $OutboxMutationsTableTable,
          LocalOutboxMutation
        >,
      ),
      LocalOutboxMutation,
      PrefetchHooks Function()
    >;
typedef $$LoadedRangesTableTableCreateCompanionBuilder =
    LoadedRangesTableCompanion Function({
      Value<int> id,
      required DateTime startDate,
      required DateTime endDate,
      required DateTime loadedAt,
    });
typedef $$LoadedRangesTableTableUpdateCompanionBuilder =
    LoadedRangesTableCompanion Function({
      Value<int> id,
      Value<DateTime> startDate,
      Value<DateTime> endDate,
      Value<DateTime> loadedAt,
    });

class $$LoadedRangesTableTableFilterComposer
    extends Composer<_$AppDatabase, $LoadedRangesTableTable> {
  $$LoadedRangesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loadedAt => $composableBuilder(
    column: $table.loadedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LoadedRangesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $LoadedRangesTableTable> {
  $$LoadedRangesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loadedAt => $composableBuilder(
    column: $table.loadedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LoadedRangesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $LoadedRangesTableTable> {
  $$LoadedRangesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<DateTime> get loadedAt =>
      $composableBuilder(column: $table.loadedAt, builder: (column) => column);
}

class $$LoadedRangesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LoadedRangesTableTable,
          LocalLoadedRange,
          $$LoadedRangesTableTableFilterComposer,
          $$LoadedRangesTableTableOrderingComposer,
          $$LoadedRangesTableTableAnnotationComposer,
          $$LoadedRangesTableTableCreateCompanionBuilder,
          $$LoadedRangesTableTableUpdateCompanionBuilder,
          (
            LocalLoadedRange,
            BaseReferences<
              _$AppDatabase,
              $LoadedRangesTableTable,
              LocalLoadedRange
            >,
          ),
          LocalLoadedRange,
          PrefetchHooks Function()
        > {
  $$LoadedRangesTableTableTableManager(
    _$AppDatabase db,
    $LoadedRangesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LoadedRangesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LoadedRangesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LoadedRangesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<DateTime> endDate = const Value.absent(),
                Value<DateTime> loadedAt = const Value.absent(),
              }) => LoadedRangesTableCompanion(
                id: id,
                startDate: startDate,
                endDate: endDate,
                loadedAt: loadedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime startDate,
                required DateTime endDate,
                required DateTime loadedAt,
              }) => LoadedRangesTableCompanion.insert(
                id: id,
                startDate: startDate,
                endDate: endDate,
                loadedAt: loadedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LoadedRangesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LoadedRangesTableTable,
      LocalLoadedRange,
      $$LoadedRangesTableTableFilterComposer,
      $$LoadedRangesTableTableOrderingComposer,
      $$LoadedRangesTableTableAnnotationComposer,
      $$LoadedRangesTableTableCreateCompanionBuilder,
      $$LoadedRangesTableTableUpdateCompanionBuilder,
      (
        LocalLoadedRange,
        BaseReferences<
          _$AppDatabase,
          $LoadedRangesTableTable,
          LocalLoadedRange
        >,
      ),
      LocalLoadedRange,
      PrefetchHooks Function()
    >;
typedef $$NotificationsTableTableCreateCompanionBuilder =
    NotificationsTableCompanion Function({
      Value<int> id,
      required int recipientId,
      required String type,
      Value<String> params,
      Value<int?> eventId,
      Value<bool> isRead,
      Value<DateTime?> readAt,
      required DateTime createdAt,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });
typedef $$NotificationsTableTableUpdateCompanionBuilder =
    NotificationsTableCompanion Function({
      Value<int> id,
      Value<int> recipientId,
      Value<String> type,
      Value<String> params,
      Value<int?> eventId,
      Value<bool> isRead,
      Value<DateTime?> readAt,
      Value<DateTime> createdAt,
      Value<int> version,
      Value<DateTime?> updatedAt,
    });

class $$NotificationsTableTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recipientId => $composableBuilder(
    column: $table.recipientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get params => $composableBuilder(
    column: $table.params,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotificationsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recipientId => $composableBuilder(
    column: $table.recipientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get params => $composableBuilder(
    column: $table.params,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotificationsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get recipientId => $composableBuilder(
    column: $table.recipientId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get params =>
      $composableBuilder(column: $table.params, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<DateTime> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$NotificationsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationsTableTable,
          LocalNotification,
          $$NotificationsTableTableFilterComposer,
          $$NotificationsTableTableOrderingComposer,
          $$NotificationsTableTableAnnotationComposer,
          $$NotificationsTableTableCreateCompanionBuilder,
          $$NotificationsTableTableUpdateCompanionBuilder,
          (
            LocalNotification,
            BaseReferences<
              _$AppDatabase,
              $NotificationsTableTable,
              LocalNotification
            >,
          ),
          LocalNotification,
          PrefetchHooks Function()
        > {
  $$NotificationsTableTableTableManager(
    _$AppDatabase db,
    $NotificationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotificationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> recipientId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> params = const Value.absent(),
                Value<int?> eventId = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<DateTime?> readAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => NotificationsTableCompanion(
                id: id,
                recipientId: recipientId,
                type: type,
                params: params,
                eventId: eventId,
                isRead: isRead,
                readAt: readAt,
                createdAt: createdAt,
                version: version,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int recipientId,
                required String type,
                Value<String> params = const Value.absent(),
                Value<int?> eventId = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<DateTime?> readAt = const Value.absent(),
                required DateTime createdAt,
                Value<int> version = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
              }) => NotificationsTableCompanion.insert(
                id: id,
                recipientId: recipientId,
                type: type,
                params: params,
                eventId: eventId,
                isRead: isRead,
                readAt: readAt,
                createdAt: createdAt,
                version: version,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationsTableTable,
      LocalNotification,
      $$NotificationsTableTableFilterComposer,
      $$NotificationsTableTableOrderingComposer,
      $$NotificationsTableTableAnnotationComposer,
      $$NotificationsTableTableCreateCompanionBuilder,
      $$NotificationsTableTableUpdateCompanionBuilder,
      (
        LocalNotification,
        BaseReferences<
          _$AppDatabase,
          $NotificationsTableTable,
          LocalNotification
        >,
      ),
      LocalNotification,
      PrefetchHooks Function()
    >;
typedef $$EventDraftsTableTableCreateCompanionBuilder =
    EventDraftsTableCompanion Function({
      required String draftId,
      Value<String> payloadJson,
      Value<int> currentStep,
      required DateTime createdAt,
      required DateTime updatedAt,
      required String tenantSlug,
      Value<String?> sourceContext,
      Value<int> rowid,
    });
typedef $$EventDraftsTableTableUpdateCompanionBuilder =
    EventDraftsTableCompanion Function({
      Value<String> draftId,
      Value<String> payloadJson,
      Value<int> currentStep,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String> tenantSlug,
      Value<String?> sourceContext,
      Value<int> rowid,
    });

class $$EventDraftsTableTableFilterComposer
    extends Composer<_$AppDatabase, $EventDraftsTableTable> {
  $$EventDraftsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentStep => $composableBuilder(
    column: $table.currentStep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tenantSlug => $composableBuilder(
    column: $table.tenantSlug,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceContext => $composableBuilder(
    column: $table.sourceContext,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventDraftsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EventDraftsTableTable> {
  $$EventDraftsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentStep => $composableBuilder(
    column: $table.currentStep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tenantSlug => $composableBuilder(
    column: $table.tenantSlug,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceContext => $composableBuilder(
    column: $table.sourceContext,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventDraftsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventDraftsTableTable> {
  $$EventDraftsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentStep => $composableBuilder(
    column: $table.currentStep,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get tenantSlug => $composableBuilder(
    column: $table.tenantSlug,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceContext => $composableBuilder(
    column: $table.sourceContext,
    builder: (column) => column,
  );
}

class $$EventDraftsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventDraftsTableTable,
          LocalEventDraft,
          $$EventDraftsTableTableFilterComposer,
          $$EventDraftsTableTableOrderingComposer,
          $$EventDraftsTableTableAnnotationComposer,
          $$EventDraftsTableTableCreateCompanionBuilder,
          $$EventDraftsTableTableUpdateCompanionBuilder,
          (
            LocalEventDraft,
            BaseReferences<
              _$AppDatabase,
              $EventDraftsTableTable,
              LocalEventDraft
            >,
          ),
          LocalEventDraft,
          PrefetchHooks Function()
        > {
  $$EventDraftsTableTableTableManager(
    _$AppDatabase db,
    $EventDraftsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventDraftsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventDraftsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventDraftsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> draftId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> currentStep = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String> tenantSlug = const Value.absent(),
                Value<String?> sourceContext = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventDraftsTableCompanion(
                draftId: draftId,
                payloadJson: payloadJson,
                currentStep: currentStep,
                createdAt: createdAt,
                updatedAt: updatedAt,
                tenantSlug: tenantSlug,
                sourceContext: sourceContext,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String draftId,
                Value<String> payloadJson = const Value.absent(),
                Value<int> currentStep = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                required String tenantSlug,
                Value<String?> sourceContext = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventDraftsTableCompanion.insert(
                draftId: draftId,
                payloadJson: payloadJson,
                currentStep: currentStep,
                createdAt: createdAt,
                updatedAt: updatedAt,
                tenantSlug: tenantSlug,
                sourceContext: sourceContext,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EventDraftsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventDraftsTableTable,
      LocalEventDraft,
      $$EventDraftsTableTableFilterComposer,
      $$EventDraftsTableTableOrderingComposer,
      $$EventDraftsTableTableAnnotationComposer,
      $$EventDraftsTableTableCreateCompanionBuilder,
      $$EventDraftsTableTableUpdateCompanionBuilder,
      (
        LocalEventDraft,
        BaseReferences<_$AppDatabase, $EventDraftsTableTable, LocalEventDraft>,
      ),
      LocalEventDraft,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$VenuesTableTableTableManager get venuesTable =>
      $$VenuesTableTableTableManager(_db, _db.venuesTable);
  $$EventsTableTableTableManager get eventsTable =>
      $$EventsTableTableTableManager(_db, _db.eventsTable);
  $$TablesTableTableTableManager get tablesTable =>
      $$TablesTableTableTableManager(_db, _db.tablesTable);
  $$DirectoryGuestsTableTableTableManager get directoryGuestsTable =>
      $$DirectoryGuestsTableTableTableManager(_db, _db.directoryGuestsTable);
  $$GuestGroupsTableTableTableManager get guestGroupsTable =>
      $$GuestGroupsTableTableTableManager(_db, _db.guestGroupsTable);
  $$GuestGroupMembershipsTableTableTableManager
  get guestGroupMembershipsTable =>
      $$GuestGroupMembershipsTableTableTableManager(
        _db,
        _db.guestGroupMembershipsTable,
      );
  $$EventGuestsTableTableTableManager get eventGuestsTable =>
      $$EventGuestsTableTableTableManager(_db, _db.eventGuestsTable);
  $$TasksTableTableTableManager get tasksTable =>
      $$TasksTableTableTableManager(_db, _db.tasksTable);
  $$StaffShiftsTableTableTableManager get staffShiftsTable =>
      $$StaffShiftsTableTableTableManager(_db, _db.staffShiftsTable);
  $$StaffTableTableTableManager get staffTable =>
      $$StaffTableTableTableManager(_db, _db.staffTable);
  $$MyEventAssignmentsTableTableTableManager get myEventAssignmentsTable =>
      $$MyEventAssignmentsTableTableTableManager(
        _db,
        _db.myEventAssignmentsTable,
      );
  $$EventHostsTableTableTableManager get eventHostsTable =>
      $$EventHostsTableTableTableManager(_db, _db.eventHostsTable);
  $$EventPassesTableTableTableManager get eventPassesTable =>
      $$EventPassesTableTableTableManager(_db, _db.eventPassesTable);
  $$CheckInLogsTableTableTableManager get checkInLogsTable =>
      $$CheckInLogsTableTableTableManager(_db, _db.checkInLogsTable);
  $$PendingScansTableTableManager get pendingScans =>
      $$PendingScansTableTableManager(_db, _db.pendingScans);
  $$PendingPassEntriesTableTableManager get pendingPassEntries =>
      $$PendingPassEntriesTableTableManager(_db, _db.pendingPassEntries);
  $$SyncMetadataTableTableTableManager get syncMetadataTable =>
      $$SyncMetadataTableTableTableManager(_db, _db.syncMetadataTable);
  $$OutboxMutationsTableTableTableManager get outboxMutationsTable =>
      $$OutboxMutationsTableTableTableManager(_db, _db.outboxMutationsTable);
  $$LoadedRangesTableTableTableManager get loadedRangesTable =>
      $$LoadedRangesTableTableTableManager(_db, _db.loadedRangesTable);
  $$NotificationsTableTableTableManager get notificationsTable =>
      $$NotificationsTableTableTableManager(_db, _db.notificationsTable);
  $$EventDraftsTableTableTableManager get eventDraftsTable =>
      $$EventDraftsTableTableTableManager(_db, _db.eventDraftsTable);
}
