import SwiftUI

/// The text field that shows the page's URL and accepts a new one, or text
/// to search for. While suggestions show, the up and down arrows move
/// through them and Escape hides them.
struct AddressBar: View {
  @Bindable var viewModel: BrowserTabViewModel
  @FocusState private var isFocused: Bool
  @State private var selection: TextSelection?

  var body: some View {
    TextField("Search or enter a web address", text: $viewModel.addressText, selection: $selection)
      .textFieldStyle(.roundedBorder)
      .addressInputTraits()
      .focused($isFocused)
      .frame(minWidth: 120, maxWidth: .infinity)
      .onSubmit(submit)
      .onKeyPress(.downArrow) {
        viewModel.highlightNextSuggestion() ? .handled : .ignored
      }
      .onKeyPress(.upArrow) {
        viewModel.highlightPreviousSuggestion() ? .handled : .ignored
      }
      .onKeyPress(.escape) {
        viewModel.dismissSuggestions() ? .handled : .ignored
      }
      .onChange(of: isFocused) {
        if !isFocused {
          viewModel.discardTypedAddress()
        }
      }
      .onChange(
        of: viewModel.isAddressBarFocusRequested, initial: true, focusAndSelectAllIfRequested)
  }

  private func submit() {
    viewModel.submitAddress()
  }

  private func focusAndSelectAllIfRequested() {
    guard viewModel.isAddressBarFocusRequested else { return }

    let text = viewModel.addressText
    isFocused = true
    selection = TextSelection(range: text.startIndex..<text.endIndex)
    viewModel.addressBarTookFocus()
  }
}
