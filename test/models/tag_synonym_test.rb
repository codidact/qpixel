require 'test_helper'

class TagSynonymTest < ActiveSupport::TestCase
  test 'removing a synonym and re-adding it with different capitalisation in one save' do
    tag = tags(:base)
    synonym = tag_synonyms(:base_synonym)

    assert tag.update(tag_synonyms_attributes: [
                        { id: synonym.id, _destroy: true },
                        { name: 'SYNONYM' }
                      ]), tag.errors.full_messages.to_sentence
    assert_equal ['SYNONYM'], tag.tag_synonyms.reload.map(&:name)
  end

  test 'a synonym name taken with different capitalisation is still a duplicate' do
    synonym = tags(:support).tag_synonyms.build(name: 'SYNONYM')

    assert_not synonym.valid?
    assert_includes synonym.errors.full_messages.to_sentence, 'already exists'
  end

  test 'two new synonyms with the same name in different capitalisation in one save' do
    tag = tags(:support)

    assert_not tag.update(tag_synonyms_attributes: [{ name: 'fresh-name' }, { name: 'FRESH-NAME' }])
  end
end
