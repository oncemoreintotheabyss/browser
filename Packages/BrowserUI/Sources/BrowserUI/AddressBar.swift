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
      .addressInputTraits()
      .focused($isFocused)
      #if os(macOS)
        // Taller than the bordered style allows.
        .textFieldStyle(.plain)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.quaternary, in: .rect(cornerRadius: 10))
        .overlay {
          RoundedRectangle(cornerRadius: 10)
            .strokeBorder(.tint, lineWidth: isFocused ? 2 : 0)
        }
      #else
        .textFieldStyle(.roundedBorder)
      #endif
      .frame(minWidth: 120, maxWidth: .infinity)
      .onSubmit(submit)
      .dropDestination(for: URL.self) { urls, _ in
        guard let url = urls.first, url.isFileURL else { return false }
        viewModel.openFile(url)
        return true
      }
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
      .onChange(of: viewModel.addressText, dropSelectionUnlessTyping)
      .onChange(
        of: viewModel.isAddressBarFocusRequested, initial: true, focusAndSelectAllIfRequested
      )
      .onChange(of: viewModel.isAddressBarLeaveRequested, leaveIfRequested)
  }

  /// Gives up the focus, leaving nothing selected, once an address is
  /// submitted.
  private func leaveIfRequested() {
    guard viewModel.isAddressBarLeaveRequested else { return }

    selection = nil
    isFocused = false
    viewModel.addressBarLeft()
  }

  /// A selection made in one address is meaningless in the next: kept, it
  /// shows part of the newly loaded URL as selected. Only typing keeps it.
  private func dropSelectionUnlessTyping() {
    guard viewModel.typedAddress == nil else { return }

    selection = nil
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
