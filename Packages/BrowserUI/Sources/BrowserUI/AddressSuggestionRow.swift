import SwiftUI

/// One suggestion: where it came from, the page's title, and its address.
struct AddressSuggestionRow: View {
  let suggestion: AddressSuggestion
  let isHighlighted: Bool

  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: suggestion.source == .bookmark ? "bookmark" : "clock")
        .foregroundStyle(.secondary)
        .frame(width: 16)
      Text(suggestion.title.isEmpty ? suggestion.url.absoluteString : suggestion.title)
        .lineLimit(1)
      Text(suggestion.url.absoluteString)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .truncationMode(.middle)
      Spacer(minLength: 0)
    }
    .padding(.horizontal, 8)
    .padding(.vertical, 5)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.tint.opacity(isHighlighted ? 0.25 : 0), in: .rect(cornerRadius: 6))
    .contentShape(.rect)
    .accessibilityAddTraits(isHighlighted ? .isSelected : [])
  }
}
