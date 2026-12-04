import SwiftUI

/// The suggestions under the address bar, the highlighted one marked. A
/// click opens one.
struct AddressSuggestionList: View {
  let viewModel: BrowserTabViewModel

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      ForEach(viewModel.visibleSuggestions) { suggestion in
        Button {
          viewModel.open(suggestion)
        } label: {
          AddressSuggestionRow(
            suggestion: suggestion,
            isHighlighted: suggestion == viewModel.highlightedSuggestion
          )
        }
        .buttonStyle(.plain)
      }
    }
    .padding(6)
    .background(.windowBackground, in: .rect(cornerRadius: 10))
    .overlay(.separator, in: .rect(cornerRadius: 10).stroke())
    .shadow(radius: 8, y: 4)
    .padding(.horizontal, 12)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Suggestions")
  }
}
