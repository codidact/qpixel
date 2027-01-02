##
# Designed to run after migrate_to_new_community.sql to align reaction types.
##

@proposals_community_id = 23
@new_community_id = 24

existing_types = ReactionType.unscoped.where(community_id: @proposals_community_id)
ReactionType.unscoped.create existing_types.map do |type|
  type.to_h.merge(community_id: @new_community_id)
end

type_map = existing_types.to_h do |type|
  [type.id, ReactionType.unscoped.find_by(community_id: @new_community_id, name: type.name)]
end

existing_types.each do |type|
  Reaction.unscoped.where(reaction_type_id: type.id)
          .update_all(reaction_type_id: type_map[type.id].id)
end
