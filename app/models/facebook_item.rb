class FacebookItem < ActiveRecord::Base
  belongs_to :keyword
  #attr_accessible :keyword_id, :body, :sentiment
  before_save :predict

  def predict
    text = body.is_a?(Hash) ? (body["message"] || body["name"]) : nil
    self.sentiment = DictionarySentiment.new.classify("en", text)[:sentiment].to_f
  end
end
