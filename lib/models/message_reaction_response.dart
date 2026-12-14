// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'int32_type.dart';
import 'message_reaction_persona_entry.dart';
import 'message_reaction_response_emoji.dart';

part 'message_reaction_response.g.dart';

@JsonSerializable()
class MessageReactionResponse {
  const MessageReactionResponse({
    required this.emoji,
    required this.count,
    required this.me,
    this.meRoot,
    this.personaReactions,
  });

  factory MessageReactionResponse.fromJson(Map<String, Object?> json) =>
      _$MessageReactionResponseFromJson(json);

  /// Whether the current user reacted as root account
  @JsonKey(includeIfNull: false, name: 'me_root')
  final bool? meRoot;

  /// The current user's personas that reacted with this emoji (other people's are not listed)
  @JsonKey(includeIfNull: false, name: 'persona_reactions')
  final List<MessageReactionPersonaEntry>? personaReactions;

  /// The emoji used for the reaction
  @JsonKey(defaultValue: _$missingMessageReactionResponseEmoji)
  final MessageReactionResponseEmoji emoji;

  /// The total number of times this reaction has been used
  @JsonKey(defaultValue: 0)
  final Int32Type count;

  /// Whether the current user has reacted with this emoji
  @JsonKey(defaultValue: false)
  final bool me;

  Map<String, Object?> toJson() => _$MessageReactionResponseToJson(this);
}

MessageReactionResponseEmoji _$missingMessageReactionResponseEmoji() =>
    MessageReactionResponseEmoji.fromJson(const <String, dynamic>{});
