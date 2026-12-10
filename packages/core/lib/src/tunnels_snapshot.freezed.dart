// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tunnels_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TunnelStatus {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TunnelStatus);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TunnelStatus()';
}


}

/// @nodoc
class $TunnelStatusCopyWith<$Res>  {
$TunnelStatusCopyWith(TunnelStatus _, $Res Function(TunnelStatus) __);
}


/// Adds pattern-matching-related methods to [TunnelStatus].
extension TunnelStatusPatterns on TunnelStatus {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Stopped value)?  stopped,TResult Function( Connecting value)?  connecting,TResult Function( Cancelled value)?  cancelled,TResult Function( Connected value)?  connected,TResult Function( Failed value)?  failed,TResult Function( Reconnecting value)?  reconnecting,TResult Function( UnknownHostKey value)?  unknownHostKey,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Stopped() when stopped != null:
return stopped(_that);case Connecting() when connecting != null:
return connecting(_that);case Cancelled() when cancelled != null:
return cancelled(_that);case Connected() when connected != null:
return connected(_that);case Failed() when failed != null:
return failed(_that);case Reconnecting() when reconnecting != null:
return reconnecting(_that);case UnknownHostKey() when unknownHostKey != null:
return unknownHostKey(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Stopped value)  stopped,required TResult Function( Connecting value)  connecting,required TResult Function( Cancelled value)  cancelled,required TResult Function( Connected value)  connected,required TResult Function( Failed value)  failed,required TResult Function( Reconnecting value)  reconnecting,required TResult Function( UnknownHostKey value)  unknownHostKey,}){
final _that = this;
switch (_that) {
case Stopped():
return stopped(_that);case Connecting():
return connecting(_that);case Cancelled():
return cancelled(_that);case Connected():
return connected(_that);case Failed():
return failed(_that);case Reconnecting():
return reconnecting(_that);case UnknownHostKey():
return unknownHostKey(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Stopped value)?  stopped,TResult? Function( Connecting value)?  connecting,TResult? Function( Cancelled value)?  cancelled,TResult? Function( Connected value)?  connected,TResult? Function( Failed value)?  failed,TResult? Function( Reconnecting value)?  reconnecting,TResult? Function( UnknownHostKey value)?  unknownHostKey,}){
final _that = this;
switch (_that) {
case Stopped() when stopped != null:
return stopped(_that);case Connecting() when connecting != null:
return connecting(_that);case Cancelled() when cancelled != null:
return cancelled(_that);case Connected() when connected != null:
return connected(_that);case Failed() when failed != null:
return failed(_that);case Reconnecting() when reconnecting != null:
return reconnecting(_that);case UnknownHostKey() when unknownHostKey != null:
return unknownHostKey(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  stopped,TResult Function()?  connecting,TResult Function()?  cancelled,TResult Function( String warning)?  connected,TResult Function( String message,  TunnelFailure failure)?  failed,TResult Function( String message,  TunnelFailure failure)?  reconnecting,TResult Function( String host,  String type,  String fingerprint)?  unknownHostKey,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Stopped() when stopped != null:
return stopped();case Connecting() when connecting != null:
return connecting();case Cancelled() when cancelled != null:
return cancelled();case Connected() when connected != null:
return connected(_that.warning);case Failed() when failed != null:
return failed(_that.message,_that.failure);case Reconnecting() when reconnecting != null:
return reconnecting(_that.message,_that.failure);case UnknownHostKey() when unknownHostKey != null:
return unknownHostKey(_that.host,_that.type,_that.fingerprint);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  stopped,required TResult Function()  connecting,required TResult Function()  cancelled,required TResult Function( String warning)  connected,required TResult Function( String message,  TunnelFailure failure)  failed,required TResult Function( String message,  TunnelFailure failure)  reconnecting,required TResult Function( String host,  String type,  String fingerprint)  unknownHostKey,}) {final _that = this;
switch (_that) {
case Stopped():
return stopped();case Connecting():
return connecting();case Cancelled():
return cancelled();case Connected():
return connected(_that.warning);case Failed():
return failed(_that.message,_that.failure);case Reconnecting():
return reconnecting(_that.message,_that.failure);case UnknownHostKey():
return unknownHostKey(_that.host,_that.type,_that.fingerprint);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  stopped,TResult? Function()?  connecting,TResult? Function()?  cancelled,TResult? Function( String warning)?  connected,TResult? Function( String message,  TunnelFailure failure)?  failed,TResult? Function( String message,  TunnelFailure failure)?  reconnecting,TResult? Function( String host,  String type,  String fingerprint)?  unknownHostKey,}) {final _that = this;
switch (_that) {
case Stopped() when stopped != null:
return stopped();case Connecting() when connecting != null:
return connecting();case Cancelled() when cancelled != null:
return cancelled();case Connected() when connected != null:
return connected(_that.warning);case Failed() when failed != null:
return failed(_that.message,_that.failure);case Reconnecting() when reconnecting != null:
return reconnecting(_that.message,_that.failure);case UnknownHostKey() when unknownHostKey != null:
return unknownHostKey(_that.host,_that.type,_that.fingerprint);case _:
  return null;

}
}

}

/// @nodoc


class Stopped extends TunnelStatus {
  const Stopped(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Stopped);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TunnelStatus.stopped()';
}


}




/// @nodoc


class Connecting extends TunnelStatus {
  const Connecting(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Connecting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TunnelStatus.connecting()';
}


}




/// @nodoc


class Cancelled extends TunnelStatus {
  const Cancelled(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Cancelled);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TunnelStatus.cancelled()';
}


}




/// @nodoc


class Connected extends TunnelStatus {
  const Connected({this.warning = ''}): super._();
  

@JsonKey() final  String warning;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConnectedCopyWith<Connected> get copyWith => _$ConnectedCopyWithImpl<Connected>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Connected&&(identical(other.warning, warning) || other.warning == warning));
}


@override
int get hashCode {
    return Object.hash(runtimeType,warning);
}

@override
String toString() {
    return 'TunnelStatus.connected(warning: $warning)';
}


}

/// @nodoc
abstract mixin class $ConnectedCopyWith<$Res> implements $TunnelStatusCopyWith<$Res> {
  factory $ConnectedCopyWith(Connected value, $Res Function(Connected) _then) = _$ConnectedCopyWithImpl;
@useResult
$Res call({
 String warning
});




}
/// @nodoc
class _$ConnectedCopyWithImpl<$Res>
    implements $ConnectedCopyWith<$Res> {
  _$ConnectedCopyWithImpl(this._self, this._then);

  final Connected _self;
  final $Res Function(Connected) _then;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? warning = null,}) {
  return _then(Connected(
warning: null == warning ? _self.warning : warning // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class Failed extends TunnelStatus {
  const Failed(this.message, {this.failure = TunnelFailure.other}): super._();
  

 final  String message;
@JsonKey() final  TunnelFailure failure;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FailedCopyWith<Failed> get copyWith => _$FailedCopyWithImpl<Failed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Failed&&(identical(other.message, message) || other.message == message)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,message,failure);
}

@override
String toString() {
    return 'TunnelStatus.failed(message: $message, failure: $failure)';
}


}

/// @nodoc
abstract mixin class $FailedCopyWith<$Res> implements $TunnelStatusCopyWith<$Res> {
  factory $FailedCopyWith(Failed value, $Res Function(Failed) _then) = _$FailedCopyWithImpl;
@useResult
$Res call({
 String message, TunnelFailure failure
});




}
/// @nodoc
class _$FailedCopyWithImpl<$Res>
    implements $FailedCopyWith<$Res> {
  _$FailedCopyWithImpl(this._self, this._then);

  final Failed _self;
  final $Res Function(Failed) _then;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,Object? failure = null,}) {
  return _then(Failed(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,failure: null == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as TunnelFailure,
  ));
}


}

/// @nodoc


class Reconnecting extends TunnelStatus {
  const Reconnecting(this.message, {this.failure = TunnelFailure.other}): super._();
  

 final  String message;
@JsonKey() final  TunnelFailure failure;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReconnectingCopyWith<Reconnecting> get copyWith => _$ReconnectingCopyWithImpl<Reconnecting>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Reconnecting&&(identical(other.message, message) || other.message == message)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,message,failure);
}

@override
String toString() {
    return 'TunnelStatus.reconnecting(message: $message, failure: $failure)';
}


}

/// @nodoc
abstract mixin class $ReconnectingCopyWith<$Res> implements $TunnelStatusCopyWith<$Res> {
  factory $ReconnectingCopyWith(Reconnecting value, $Res Function(Reconnecting) _then) = _$ReconnectingCopyWithImpl;
@useResult
$Res call({
 String message, TunnelFailure failure
});




}
/// @nodoc
class _$ReconnectingCopyWithImpl<$Res>
    implements $ReconnectingCopyWith<$Res> {
  _$ReconnectingCopyWithImpl(this._self, this._then);

  final Reconnecting _self;
  final $Res Function(Reconnecting) _then;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,Object? failure = null,}) {
  return _then(Reconnecting(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,failure: null == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as TunnelFailure,
  ));
}


}

/// @nodoc


class UnknownHostKey extends TunnelStatus {
  const UnknownHostKey({required this.host, required this.type, required this.fingerprint}): super._();
  

 final  String host;
 final  String type;
 final  String fingerprint;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UnknownHostKeyCopyWith<UnknownHostKey> get copyWith => _$UnknownHostKeyCopyWithImpl<UnknownHostKey>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is UnknownHostKey&&(identical(other.host, host) || other.host == host)&&(identical(other.type, type) || other.type == type)&&(identical(other.fingerprint, fingerprint) || other.fingerprint == fingerprint));
}


@override
int get hashCode {
    return Object.hash(runtimeType,host,type,fingerprint);
}

@override
String toString() {
    return 'TunnelStatus.unknownHostKey(host: $host, type: $type, fingerprint: $fingerprint)';
}


}

/// @nodoc
abstract mixin class $UnknownHostKeyCopyWith<$Res> implements $TunnelStatusCopyWith<$Res> {
  factory $UnknownHostKeyCopyWith(UnknownHostKey value, $Res Function(UnknownHostKey) _then) = _$UnknownHostKeyCopyWithImpl;
@useResult
$Res call({
 String host, String type, String fingerprint
});




}
/// @nodoc
class _$UnknownHostKeyCopyWithImpl<$Res>
    implements $UnknownHostKeyCopyWith<$Res> {
  _$UnknownHostKeyCopyWithImpl(this._self, this._then);

  final UnknownHostKey _self;
  final $Res Function(UnknownHostKey) _then;

/// Create a copy of TunnelStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? host = null,Object? type = null,Object? fingerprint = null,}) {
  return _then(UnknownHostKey(
host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,fingerprint: null == fingerprint ? _self.fingerprint : fingerprint // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$TunnelActivity {

 DateTime get at; TunnelStatus get status;
/// Create a copy of TunnelActivity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TunnelActivityCopyWith<TunnelActivity> get copyWith => _$TunnelActivityCopyWithImpl<TunnelActivity>(this as TunnelActivity, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TunnelActivity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TunnelActivity&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.status, _this.status) || other.status == _this.status));
}


@override
int get hashCode {
  final _this = this as TunnelActivity;
  return Object.hash(runtimeType,_this.at,_this.status);
}

@override
String toString() {
  final _this = this as TunnelActivity;
  return 'TunnelActivity(at: ${_this.at}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $TunnelActivityCopyWith<$Res>  {
  factory $TunnelActivityCopyWith(TunnelActivity value, $Res Function(TunnelActivity) _then) = _$TunnelActivityCopyWithImpl;
@useResult
$Res call({
 DateTime at, TunnelStatus status
});


$TunnelStatusCopyWith<$Res> get status;

}
/// @nodoc
class _$TunnelActivityCopyWithImpl<$Res>
    implements $TunnelActivityCopyWith<$Res> {
  _$TunnelActivityCopyWithImpl(this._self, this._then);

  final TunnelActivity _self;
  final $Res Function(TunnelActivity) _then;

/// Create a copy of TunnelActivity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? at = null,Object? status = null,}) {
  return _then(TunnelActivity(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TunnelStatus,
  ));
}
/// Create a copy of TunnelActivity
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TunnelStatusCopyWith<$Res> get status {
  
  return $TunnelStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}
}


/// Adds pattern-matching-related methods to [TunnelActivity].
extension TunnelActivityPatterns on TunnelActivity {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TunnelActivity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TunnelActivity() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TunnelActivity value)  $default,){
final _that = this;
switch (_that) {
case _TunnelActivity():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TunnelActivity value)?  $default,){
final _that = this;
switch (_that) {
case _TunnelActivity() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime at,  TunnelStatus status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TunnelActivity() when $default != null:
return $default(_that.at,_that.status);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime at,  TunnelStatus status)  $default,) {final _that = this;
switch (_that) {
case _TunnelActivity():
return $default(_that.at,_that.status);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime at,  TunnelStatus status)?  $default,) {final _that = this;
switch (_that) {
case _TunnelActivity() when $default != null:
return $default(_that.at,_that.status);case _:
  return null;

}
}

}

/// @nodoc


class _TunnelActivity extends TunnelActivity {
  const _TunnelActivity({required this.at, required this.status}): super._();
  

@override final  DateTime at;
@override final  TunnelStatus status;

/// Create a copy of TunnelActivity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TunnelActivityCopyWith<_TunnelActivity> get copyWith => __$TunnelActivityCopyWithImpl<_TunnelActivity>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TunnelActivity&&(identical(other.at, at) || other.at == at)&&(identical(other.status, status) || other.status == status));
}


@override
int get hashCode {
    return Object.hash(runtimeType,at,status);
}

@override
String toString() {
    return 'TunnelActivity(at: $at, status: $status)';
}


}

/// @nodoc
abstract mixin class _$TunnelActivityCopyWith<$Res> implements $TunnelActivityCopyWith<$Res> {
  factory _$TunnelActivityCopyWith(_TunnelActivity value, $Res Function(_TunnelActivity) _then) = __$TunnelActivityCopyWithImpl;
@override @useResult
$Res call({
 DateTime at, TunnelStatus status
});


@override $TunnelStatusCopyWith<$Res> get status;

}
/// @nodoc
class __$TunnelActivityCopyWithImpl<$Res>
    implements _$TunnelActivityCopyWith<$Res> {
  __$TunnelActivityCopyWithImpl(this._self, this._then);

  final _TunnelActivity _self;
  final $Res Function(_TunnelActivity) _then;

/// Create a copy of TunnelActivity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? at = null,Object? status = null,}) {
  return _then(_TunnelActivity(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TunnelStatus,
  ));
}

/// Create a copy of TunnelActivity
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TunnelStatusCopyWith<$Res> get status {
  
  return $TunnelStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}
}

/// @nodoc
mixin _$TunnelsSnapshot {

 List<Tunnel> get tunnels; Map<String, TunnelStatus> get statuses; Map<String, TunnelColour> get groupColours; Map<String, List<TunnelActivity>> get activity;
/// Create a copy of TunnelsSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TunnelsSnapshotCopyWith<TunnelsSnapshot> get copyWith => _$TunnelsSnapshotCopyWithImpl<TunnelsSnapshot>(this as TunnelsSnapshot, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TunnelsSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TunnelsSnapshot&&const DeepCollectionEquality().equals(other.tunnels, _this.tunnels)&&const DeepCollectionEquality().equals(other.statuses, _this.statuses)&&const DeepCollectionEquality().equals(other.groupColours, _this.groupColours)&&const DeepCollectionEquality().equals(other.activity, _this.activity));
}


@override
int get hashCode {
  final _this = this as TunnelsSnapshot;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.tunnels),const DeepCollectionEquality().hash(_this.statuses),const DeepCollectionEquality().hash(_this.groupColours),const DeepCollectionEquality().hash(_this.activity));
}

@override
String toString() {
  final _this = this as TunnelsSnapshot;
  return 'TunnelsSnapshot(tunnels: ${_this.tunnels}, statuses: ${_this.statuses}, groupColours: ${_this.groupColours}, activity: ${_this.activity})';
}


}

/// @nodoc
abstract mixin class $TunnelsSnapshotCopyWith<$Res>  {
  factory $TunnelsSnapshotCopyWith(TunnelsSnapshot value, $Res Function(TunnelsSnapshot) _then) = _$TunnelsSnapshotCopyWithImpl;
@useResult
$Res call({
 List<Tunnel> tunnels, Map<String, TunnelStatus> statuses, Map<String, TunnelColour> groupColours, Map<String, List<TunnelActivity>> activity
});




}
/// @nodoc
class _$TunnelsSnapshotCopyWithImpl<$Res>
    implements $TunnelsSnapshotCopyWith<$Res> {
  _$TunnelsSnapshotCopyWithImpl(this._self, this._then);

  final TunnelsSnapshot _self;
  final $Res Function(TunnelsSnapshot) _then;

/// Create a copy of TunnelsSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tunnels = null,Object? statuses = null,Object? groupColours = null,Object? activity = null,}) {
  return _then(TunnelsSnapshot(
tunnels: null == tunnels ? _self.tunnels : tunnels // ignore: cast_nullable_to_non_nullable
as List<Tunnel>,statuses: null == statuses ? _self.statuses : statuses // ignore: cast_nullable_to_non_nullable
as Map<String, TunnelStatus>,groupColours: null == groupColours ? _self.groupColours : groupColours // ignore: cast_nullable_to_non_nullable
as Map<String, TunnelColour>,activity: null == activity ? _self.activity : activity // ignore: cast_nullable_to_non_nullable
as Map<String, List<TunnelActivity>>,
  ));
}

}


/// Adds pattern-matching-related methods to [TunnelsSnapshot].
extension TunnelsSnapshotPatterns on TunnelsSnapshot {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TunnelsSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TunnelsSnapshot() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TunnelsSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _TunnelsSnapshot():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TunnelsSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _TunnelsSnapshot() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Tunnel> tunnels,  Map<String, TunnelStatus> statuses,  Map<String, TunnelColour> groupColours,  Map<String, List<TunnelActivity>> activity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TunnelsSnapshot() when $default != null:
return $default(_that.tunnels,_that.statuses,_that.groupColours,_that.activity);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Tunnel> tunnels,  Map<String, TunnelStatus> statuses,  Map<String, TunnelColour> groupColours,  Map<String, List<TunnelActivity>> activity)  $default,) {final _that = this;
switch (_that) {
case _TunnelsSnapshot():
return $default(_that.tunnels,_that.statuses,_that.groupColours,_that.activity);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Tunnel> tunnels,  Map<String, TunnelStatus> statuses,  Map<String, TunnelColour> groupColours,  Map<String, List<TunnelActivity>> activity)?  $default,) {final _that = this;
switch (_that) {
case _TunnelsSnapshot() when $default != null:
return $default(_that.tunnels,_that.statuses,_that.groupColours,_that.activity);case _:
  return null;

}
}

}

/// @nodoc


class _TunnelsSnapshot extends TunnelsSnapshot {
  const _TunnelsSnapshot({ List<Tunnel> tunnels = const [],  Map<String, TunnelStatus> statuses = const {},  Map<String, TunnelColour> groupColours = const {},  Map<String, List<TunnelActivity>> activity = const {}}): _tunnels = tunnels,_statuses = statuses,_groupColours = groupColours,_activity = activity,super._();
  

 final  List<Tunnel> _tunnels;
@override@JsonKey() List<Tunnel> get tunnels {
  if (_tunnels is EqualUnmodifiableListView) return _tunnels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tunnels);
}

 final  Map<String, TunnelStatus> _statuses;
@override@JsonKey() Map<String, TunnelStatus> get statuses {
  if (_statuses is EqualUnmodifiableMapView) return _statuses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_statuses);
}

 final  Map<String, TunnelColour> _groupColours;
@override@JsonKey() Map<String, TunnelColour> get groupColours {
  if (_groupColours is EqualUnmodifiableMapView) return _groupColours;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_groupColours);
}

 final  Map<String, List<TunnelActivity>> _activity;
@override@JsonKey() Map<String, List<TunnelActivity>> get activity {
  if (_activity is EqualUnmodifiableMapView) return _activity;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_activity);
}


/// Create a copy of TunnelsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TunnelsSnapshotCopyWith<_TunnelsSnapshot> get copyWith => __$TunnelsSnapshotCopyWithImpl<_TunnelsSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TunnelsSnapshot&&const DeepCollectionEquality().equals(other.tunnels, _tunnels)&&const DeepCollectionEquality().equals(other.statuses, _statuses)&&const DeepCollectionEquality().equals(other.groupColours, _groupColours)&&const DeepCollectionEquality().equals(other.activity, _activity));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_tunnels),const DeepCollectionEquality().hash(_statuses),const DeepCollectionEquality().hash(_groupColours),const DeepCollectionEquality().hash(_activity));
}

@override
String toString() {
    return 'TunnelsSnapshot(tunnels: $tunnels, statuses: $statuses, groupColours: $groupColours, activity: $activity)';
}


}

/// @nodoc
abstract mixin class _$TunnelsSnapshotCopyWith<$Res> implements $TunnelsSnapshotCopyWith<$Res> {
  factory _$TunnelsSnapshotCopyWith(_TunnelsSnapshot value, $Res Function(_TunnelsSnapshot) _then) = __$TunnelsSnapshotCopyWithImpl;
@override @useResult
$Res call({
 List<Tunnel> tunnels, Map<String, TunnelStatus> statuses, Map<String, TunnelColour> groupColours, Map<String, List<TunnelActivity>> activity
});




}
/// @nodoc
class __$TunnelsSnapshotCopyWithImpl<$Res>
    implements _$TunnelsSnapshotCopyWith<$Res> {
  __$TunnelsSnapshotCopyWithImpl(this._self, this._then);

  final _TunnelsSnapshot _self;
  final $Res Function(_TunnelsSnapshot) _then;

/// Create a copy of TunnelsSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tunnels = null,Object? statuses = null,Object? groupColours = null,Object? activity = null,}) {
  return _then(_TunnelsSnapshot(
tunnels: null == tunnels ? _self._tunnels : tunnels // ignore: cast_nullable_to_non_nullable
as List<Tunnel>,statuses: null == statuses ? _self._statuses : statuses // ignore: cast_nullable_to_non_nullable
as Map<String, TunnelStatus>,groupColours: null == groupColours ? _self._groupColours : groupColours // ignore: cast_nullable_to_non_nullable
as Map<String, TunnelColour>,activity: null == activity ? _self._activity : activity // ignore: cast_nullable_to_non_nullable
as Map<String, List<TunnelActivity>>,
  ));
}


}

// dart format on
