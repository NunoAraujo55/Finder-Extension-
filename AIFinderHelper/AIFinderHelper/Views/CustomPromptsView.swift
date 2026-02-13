import SwiftUI

struct CustomPromptsView: View {
    @StateObject private var manager = CustomPromptManager.shared
    @State private var editingPrompt: CustomPrompt?
    @State private var showingEditor = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Custom Prompts")
                    .font(.headline)
                Spacer()
                Button(action: {
                    editingPrompt = nil
                    showingEditor = true
                }) {
                    Label("Add", systemImage: "plus")
                }
            }

            Text("Custom prompts appear in the Finder right-click menu. Use {content} as a placeholder for the file content.")
                .font(.caption)
                .foregroundColor(.secondary)

            if manager.prompts.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "text.cursor")
                        .font(.system(size: 28))
                        .foregroundColor(.secondary)
                    Text("No custom prompts yet")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("Add a prompt to see it in your Finder context menu.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                List {
                    ForEach(manager.prompts) { prompt in
                        HStack(spacing: 10) {
                            Image(systemName: prompt.icon)
                                .foregroundColor(.accentColor)
                                .frame(width: 20)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(prompt.name)
                                    .font(.system(size: 13, weight: .medium))
                                Text(prompt.promptTemplate.prefix(60) + (prompt.promptTemplate.count > 60 ? "..." : ""))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Button(action: {
                                editingPrompt = prompt
                                showingEditor = true
                            }) {
                                Image(systemName: "pencil")
                                    .font(.caption)
                            }
                            .buttonStyle(.borderless)

                            Button(action: {
                                manager.delete(prompt)
                            }) {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete(perform: manager.delete)
                }
                .listStyle(.bordered)
                .frame(minHeight: 120, maxHeight: 200)
            }
        }
        .padding(20)
        .sheet(isPresented: $showingEditor) {
            CustomPromptEditorView(
                prompt: editingPrompt,
                onSave: { prompt in
                    if editingPrompt != nil {
                        manager.update(prompt)
                    } else {
                        manager.add(prompt)
                    }
                    showingEditor = false
                },
                onCancel: {
                    showingEditor = false
                }
            )
        }
    }
}

// MARK: - Editor Sheet

struct CustomPromptEditorView: View {
    let prompt: CustomPrompt?
    let onSave: (CustomPrompt) -> Void
    let onCancel: () -> Void

    @State private var name: String = ""
    @State private var icon: String = "star"
    @State private var promptTemplate: String = ""

    private let iconOptions = [
        "star", "bolt", "doc.text", "magnifyingglass", "text.alignleft",
        "checkmark.circle", "lightbulb", "pencil", "wand.and.stars", "brain"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(prompt == nil ? "New Custom Prompt" : "Edit Prompt")
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                Text("Name")
                    .font(.subheadline).fontWeight(.medium)
                TextField("e.g. Code Review", text: $name)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Icon")
                    .font(.subheadline).fontWeight(.medium)
                HStack(spacing: 8) {
                    ForEach(iconOptions, id: \.self) { iconName in
                        Button(action: { icon = iconName }) {
                            Image(systemName: iconName)
                                .font(.system(size: 16))
                                .frame(width: 28, height: 28)
                                .background(icon == iconName ? Color.accentColor.opacity(0.2) : Color.clear)
                                .cornerRadius(6)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Prompt Template")
                    .font(.subheadline).fontWeight(.medium)
                Text("Use {content} where the file content should be inserted.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextEditor(text: $promptTemplate)
                    .font(.system(size: 12, design: .monospaced))
                    .frame(minHeight: 100, maxHeight: 160)
                    .border(Color.secondary.opacity(0.3), width: 1)
            }

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    let result = CustomPrompt(
                        id: prompt?.id ?? UUID(),
                        name: name.trimmingCharacters(in: .whitespaces),
                        icon: icon,
                        promptTemplate: promptTemplate
                    )
                    onSave(result)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || promptTemplate.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 440)
        .onAppear {
            if let prompt = prompt {
                name = prompt.name
                icon = prompt.icon
                promptTemplate = prompt.promptTemplate
            } else {
                promptTemplate = "Analyze the following document and {content}"
            }
        }
    }
}
