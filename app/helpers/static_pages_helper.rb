module StaticPagesHelper
  # 言葉の途中で折れないように、文を「|」で区切ってひとまとまりにする
  def lp_phrases(text)
    safe_join(text.split("|").map { |phrase| tag.span(phrase, class: "lp-phrase") })
  end
end
