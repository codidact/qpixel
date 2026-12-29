class TagSynonym < ApplicationRecord
  belongs_to :tag
  has_one :community, through: :tag

  validates :name, presence: true, format: { with: /[^ \t]+/, message: 'Tag names may not include spaces' }
  validate :name_unique

  private

  # Checks whether the name of this synonym is not already taken by a tag or synonym in the same community.
  # Names are compared without regard to capitalisation, as tag names are. A synonym that is being removed
  # in the same save (marked for destruction through nested attributes) does not block re-adding its name
  # with different capitalisation, and neither does this record itself.
  def name_unique
    return if name.blank? || tag.nil? || marked_for_destruction?

    siblings = tag.tag_synonyms.target
    duplicate_sibling = siblings.any? do |sibling|
      !sibling.equal?(self) && !(id.present? && sibling.id == id) &&
        !sibling.marked_for_destruction? && sibling.name.to_s.downcase == name.downcase
    end
    excluded_ids = siblings.select(&:marked_for_destruction?).map(&:id).compact
    excluded_ids << id if id.present?

    synonyms = TagSynonym.joins(:tag)
                         .where(tags: { community_id: tag.community_id })
                         .where('LOWER(tag_synonyms.name) = ?', name.downcase)
    synonyms = synonyms.where.not(id: excluded_ids) if excluded_ids.any?

    if duplicate_sibling || synonyms.exists?
      errors.add(:base, "A tag synonym with the name #{name} already exists.")
    elsif Tag.unscoped.where(community_id: tag.community_id).where('LOWER(tags.name) = ?', name.downcase).exists?
      errors.add(:base, "A tag with the name #{name} already exists.")
    end
  end
end
