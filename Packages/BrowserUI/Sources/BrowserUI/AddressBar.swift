import SwiftUI

/// The text field that shows the page's URL and accepts a new one, or text
/// to search for.
struct AddressBar: View {
  @Bindable var viewModel: BrowserTabViewModel
  @FocusState private var isFocused: Bool
  @State private var selection: TextSelection?

  var body: some View {
    TextField("Search or enter a web address", text: $viewModel.addressText, selection: $selection)
      .textFieldStyle(.roundedBorder)
      .autocorrectionDisabled()
      .focused($isFocused)
      .frame(minWidth: 200, idealWidth: 480, maxWidth: 720)
      .onSubmit(submit)
      .onChange(of: isFocused) {
        if !isFocused {
          viewModel.discardTypedAddress()
        }
      }
      .onChange(of: viewModel.addressBarFocusRequestCount, focusAndSelectAll)
  }

  private func submit() {
    viewModel.submitAddress()
  }

  private func focusAndSelectAll() {
    let text = viewModel.addressText
    isFocused = true
    selection = TextSelection(range: text.startIndex..<text.endIndex)
  }
}
