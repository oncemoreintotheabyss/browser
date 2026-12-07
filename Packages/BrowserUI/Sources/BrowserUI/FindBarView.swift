import SwiftUI

/// The find bar under the navigation bar: a field, how many matches, and
/// buttons for the previous and next match and to close the bar. Return
/// goes to the next match; Escape closes the bar.
struct FindBarView: View {
  let viewModel: BrowserTabViewModel
  @FocusState private var isFocused: Bool

  var body: some View {
    let findBar = viewModel.findBar
    HStack(spacing: 8) {
      TextField("Find in Page", text: text)
        .textFieldStyle(.roundedBorder)
        .focused($isFocused)
        .frame(maxWidth: 280)
        .onSubmit { Task { await viewModel.findNext() } }
        .onKeyPress(.escape) {
          viewModel.hideFindBar()
          return .handled
        }
      Text(findBar.summary)
        .font(.caption)
        .foregroundStyle(.secondary)
        .monospacedDigit()
      Button("Previous Match", systemImage: "chevron.up") {
        Task { await viewModel.findPrevious() }
      }
      .labelStyle(.iconOnly)
      .disabled(findBar.text.isEmpty)
      Button("Next Match", systemImage: "chevron.down") {
        Task { await viewModel.findNext() }
      }
      .labelStyle(.iconOnly)
      .disabled(findBar.text.isEmpty)
      Spacer()
      Button("Done", action: viewModel.hideFindBar)
    }
    .buttonStyle(.borderless)
    .padding(.horizontal, 12)
    .padding(.vertical, 6)
    .onChange(of: findBar.isFocusRequested, initial: true) {
      guard findBar.isFocusRequested else { return }

      isFocused = true
      findBar.fieldTookFocus()
    }
  }

  /// The field's text; each change searches from the start.
  private var text: Binding<String> {
    Binding {
      viewModel.findBar.text
    } set: { newText in
      Task { await viewModel.find(newText) }
    }
  }
}
