import BTHIDKit
import SwiftUI

struct CustomizeView: View {
    @Environment(\.hid) private var hid
    @EnvironmentObject private var store: AirBoardStore
    @Environment(\.dismiss) private var dismiss
    @State private var section = 0
    @State private var editingShortcut: ShortcutItem?
    @State private var editingSnippet: SnippetItem?
    @State private var showShortcutEditor = false
    @State private var showSnippetEditor = false

    var body: some View {
        #if os(macOS)
            NavigationStack { content }
        #else
            NavigationView { content }
                .navigationViewStyle(.stack)
        #endif
    }

    private var content: some View {
        VStack(spacing: 0) {
            Picker("", selection: $section) {
                Text("快捷键").tag(0)
                Text("文本片段").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 14)
            .padding(.top, 8)
            Group {
                if section == 0 { shortcutList } else { snippetList }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(AirBoardTheme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .navigationTitle("自定义")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("完成") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap()
                        if section == 0 {
                            editingShortcut = ShortcutItem(name: "", usePrimary: true, shift: false, alt: false, key: "c")
                            showShortcutEditor = true
                        } else {
                            editingSnippet = SnippetItem(title: "", text: "")
                            showSnippetEditor = true
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showShortcutEditor) {
                if let item = editingShortcut {
                    ShortcutEditorView(item: item) { saved in
                        if let index = store.shortcuts.firstIndex(where: { $0.id == saved.id }) {
                            store.shortcuts[index] = saved
                        } else {
                            store.shortcuts.append(saved)
                        }
                    }
                    .environmentObject(store)
                }
            }
            .sheet(isPresented: $showSnippetEditor) {
                if let item = editingSnippet {
                    SnippetEditorView(item: item) { saved in
                        if let index = store.snippets.firstIndex(where: { $0.id == saved.id }) {
                            store.snippets[index] = saved
                        } else {
                            store.snippets.append(saved)
                        }
                    }
                }
            }
    }

    private var shortcutList: some View {
        List {
            ForEach(store.shortcuts) { item in
                HStack(spacing: 10) {
                    Button {
                        store.send(item, via: hid)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.displayName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text("点击发送")
                                    .font(.caption2)
                                    .foregroundStyle(AirBoardTheme.muted)
                            }
                            Spacer()
                            Text(store.shortcutLabel(item))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AirBoardTheme.accent)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(AirBoardTheme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                        }
                    }
                    .buttonStyle(.plain)
                    Button {
                        editingShortcut = item
                        showShortcutEditor = true
                    } label: {
                        Image(systemName: "pencil").font(.caption)
                            .foregroundStyle(AirBoardTheme.muted)
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.vertical, 4)
                .listRowBackground(AirBoardTheme.card)
            }
            .onDelete { offsets in
                store.shortcuts.remove(atOffsets: offsets)
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if store.shortcuts.isEmpty {
                emptyHint("还没有快捷键，点右上角 ＋ 添加")
            }
        }
    }

    private var snippetList: some View {
        List {
            ForEach(store.snippets) { item in
                HStack(spacing: 10) {
                    Button {
                        store.send(item, via: hid)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title.isEmpty ? "未命名" : item.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text(item.text)
                                .font(.caption)
                                .foregroundStyle(AirBoardTheme.muted)
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    Button {
                        editingSnippet = item
                        showSnippetEditor = true
                    } label: {
                        Image(systemName: "pencil").font(.caption)
                            .foregroundStyle(AirBoardTheme.muted)
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.vertical, 4)
                .listRowBackground(AirBoardTheme.card)
            }
            .onDelete { offsets in
                store.snippets.remove(atOffsets: offsets)
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if store.snippets.isEmpty {
                emptyHint("还没有文本片段，点右上角 ＋ 添加")
            }
        }
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(AirBoardTheme.muted)
            .multilineTextAlignment(.center)
    }
}

// MARK: - 快捷键编辑

private struct ShortcutEditorView: View {
    @EnvironmentObject private var store: AirBoardStore
    @Environment(\.dismiss) private var dismiss
    @State private var item: ShortcutItem
    let onSave: (ShortcutItem) -> Void

    init(item: ShortcutItem, onSave: @escaping (ShortcutItem) -> Void) {
        _item = State(initialValue: item)
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            Form {
                Section("名称") {
                    TextField("如：复制 / 切到下一标签", text: $item.name)
                }
                Section("组合键（按当前 \(store.layout.title) 布局发送）") {
                    Toggle("主修饰键（\(store.layout.primaryName)）", isOn: $item.usePrimary)
                    Toggle("Alt / Option", isOn: $item.alt)
                    Toggle("Shift", isOn: $item.shift)
                    Picker("按键", selection: $item.key) {
                        ForEach(AirBoardKeys.selectable, id: \.0) { key, label in
                            Text(label).tag(key)
                        }
                    }
                }
                Section {
                    Text("预览：\(store.shortcutLabel(item))")
                        .font(.headline)
                        .foregroundStyle(AirBoardTheme.accent)
                }
            }
            .navigationTitle("编辑快捷键")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        onSave(item)
                        dismiss()
                    }
                    .disabled(item.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
        .preferredColorScheme(.dark)
    }
}

// MARK: - 文本片段编辑

private struct SnippetEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var item: SnippetItem
    let onSave: (SnippetItem) -> Void

    init(item: SnippetItem, onSave: @escaping (SnippetItem) -> Void) {
        _item = State(initialValue: item)
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            Form {
                Section("标题") {
                    TextField("如：常用回复", text: $item.title)
                }
                Section(header: Text("内容"), footer: Text("通过模拟键盘逐字输入，仅支持英文、数字与符号，暂不支持中文。")) {
                    TextEditor(text: $item.text)
                        .frame(minHeight: 110)
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
                }
            }
            .navigationTitle("编辑文本片段")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        onSave(item)
                        dismiss()
                    }
                    .disabled(item.text.isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
        .preferredColorScheme(.dark)
    }
}
