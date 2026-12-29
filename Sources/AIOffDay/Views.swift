import SwiftUI
import Core


struct FullScreenReminder: View {
    let name: String
    let interactive: Bool
    let quits: Bool
    let duration: TimeInterval
    let choose: (Allowance?) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var elapsed = false

    var body: some View {
        GeometryReader { geometry in
            let size = min(64, max(25, min(geometry.size.width / 19, geometry.size.height / 11)))
            ZStack {
                Color(red: 0.025, green: 0.062, blue: 0.145).opacity(0.94)
                VStack(spacing: size * 0.55) {
                    HStack(spacing: size * 0.44) {
                        SignMark().frame(width: size * 2.6)
                        VStack(alignment: .leading, spacing: size * 0.16) {
                            Text("AI 今日休班")
                                .font(.system(size: size, weight: .bold))
                            HStack(spacing: size * 0.18) {
                                Image(systemName: "arrow.turn.up.left")
                                Text("请走人工通道")
                            }.font(.system(size: size * 0.5, weight: .medium))
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(size * 0.5)
                    .background(signBlue, in: RoundedRectangle(cornerRadius: size * 0.38))
                    .overlay {
                        RoundedRectangle(cornerRadius: size * 0.28)
                            .strokeBorder(.white, lineWidth: max(2, size * 0.05)).padding(size * 0.11)
                    }
                    .accessibilityElement(children: .combine)
                    Text("AI off day   /   " + name)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white.opacity(0.84))
                        .lineLimit(1).truncationMode(.middle)

                    if interactive {
                        VStack(spacing: 18) {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: geometry.size.width < 650 ? 2 : 4), spacing: 10) {
                                Button(quits ? "退出应用并返回" : "返回") { choose(nil) }
                                    .buttonStyle(.borderedProminent).tint(signBlue)
                                    .keyboardShortcut(.cancelAction)
                                ForEach(Allowance.allCases, id: \.self) { option in
                                    Button("允许 " + option.rawValue) { choose(option) }
                                        .buttonStyle(.bordered)
                                }
                            }.frame(maxWidth: 610).controlSize(.large).environment(\.colorScheme, .dark)
                            Text("按 Esc 或等待 " + String(Int(duration)) + (quits ? " 秒后退出应用并返回" : " 秒后自动返回"))
                                .foregroundStyle(.white.opacity(0.72))
                        }
                    }
                    if !reduceMotion {
                        Capsule().fill(.white.opacity(0.18))
                            .overlay {
                                Capsule().fill(.white.opacity(0.8))
                                    .scaleEffect(x: elapsed ? 0 : 1, anchor: .leading)
                            }
                            .frame(width: 120, height: 2)
                            .onAppear {
                                withAnimation(.linear(duration: duration)) { elapsed = true }
                            }
                    }
                }.padding(24)
            }
        }.ignoresSafeArea()
    }
}

struct Dashboard: View {
    @ObservedObject var model: Monitor
    @State private var editing = false
    @State private var command = ""
    @State private var error = ""
    private let week = [2,3,4,5,6,7,1]
    private let labels = ["日","一","二","三","四","五","六"]
    private var heading: String {
        if model.paused { return "临时放行" }
        if model.prefs.days.isEmpty { return "哪几天让 AI 休班？" }
        return model.active ? "AI 今日休班" : "今天正常通行"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                if editing { SignMark().frame(width: 26) }
                Text("AI off day").font(.system(size: 17, weight: .bold))
                Spacer()
                Button(editing ? "完成" : "管理工具") { editing.toggle(); error = "" }
                    .buttonStyle(.link)
            }
            if editing { rules } else { today }
            Spacer(minLength: 0)
            Divider()
            HStack {
                Button("预览全屏提醒") { guard model.hud.panel == nil else { return }; model.hud.show("预览 · 不更改设置", interactive: true) }
                Spacer()
                Button("退出") { NSApp.terminate(nil) }.buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }.padding(20).frame(width: 356, height: 476).tint(signBlue)
    }
    private var today: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 12) {
                SignMark().frame(width: 65)
                VStack(alignment: .leading, spacing: 4) {
                    Text(heading).font(.system(size: 20, weight: .bold)).lineLimit(1).minimumScaleFactor(0.75)
                    if model.paused {
                        Text("恢复时间 " + model.prefs.pausedUntil.formatted(date: .omitted, time: .shortened))
                    } else if model.active {
                        Label("请走人工通道", systemImage: "arrow.turn.up.left")
                    } else {
                        Text("点选下方日期，设置每周停问日")
                    }
                }
                Spacer(minLength: 0)
            }.foregroundStyle(.white).padding(12)
                .background(signBlue, in: RoundedRectangle(cornerRadius: 13))
                .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(.white, lineWidth: 1.5).padding(4) }
            HStack(spacing: 0) {
                ForEach(week, id: \.self) { day in
                    let selected = model.prefs.days.contains(day)
                    let current = day == Calendar.current.component(.weekday, from: model.now)
                    Button {
                        if selected { model.prefs.days.remove(day) } else { model.prefs.days.insert(day) }
                    } label: {
                        VStack(spacing: 6) {
                            Text(labels[day-1]).fontWeight(.medium).frame(width: 34,height: 34)
                                .foregroundStyle(selected ? Color.white : Color.primary)
                                .background(selected ? signBlue : Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                            Circle().fill(current ? Color.primary : Color.clear).frame(width: 4,height: 4)
                        }.frame(maxWidth: .infinity).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("星期" + labels[day-1])
                        .accessibilityValue(selected ? "停问日" : "自由使用")
                }
            }
            Divider()
            HStack {
                Text("应用与终端").fontWeight(.medium)
                Spacer()
                if !model.failed.isEmpty {
                    Button("恢复失败，重试") { model.retryRestore() }.buttonStyle(.link)
                } else if !model.available {
                    Text("终端检测不可用").font(.caption).foregroundStyle(.secondary)
                }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    if visibleRules.isEmpty { Text("暂未检测到匹配工具").foregroundStyle(.secondary) }
                    ForEach(visibleRules) { rule in
                        HStack {
                            Image(systemName: rule.kind == .cli ? "terminal" : "macwindow").frame(width: 18)
                            Text(rule.title).lineLimit(1)
                            Spacer()
                            if model.waiting.contains(rule.key) {
                                Text("待恢复").font(.caption).foregroundStyle(.secondary)
                            }
                            if model.prefs.ignored.contains(rule.id) {
                                Image(systemName: "bell.slash")
                            } else if rule.kind == .app {
                                Menu {
                                    ForEach(Allowance.allCases, id: \.self) { period in
                                        Button("允许 " + period.rawValue) { model.prefs.allow(rule, for: period) }
                                    }
                                    if granted(rule) != nil {
                                        Button("结束允许") { model.prefs.allow(rule, for: nil) }
                                    }
                                } label: {
                                    if let end = granted(rule) {
                                        Text("至 " + end.formatted(date: .omitted, time: .shortened))
                                    } else { Text("临时允许") }
                                }.fixedSize().disabled(!model.active && granted(rule) == nil)
                            }
                        }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.frame(height: 74)
            Button {
                model.prefs.pausedUntil = model.paused ? .distantPast : Date().addingTimeInterval(3600)
            } label: {
                Text(model.paused ? "恢复提醒" : "暂停提醒一小时").frame(maxWidth: .infinity)
            }.controlSize(.large).disabled(!model.active && !model.paused)
        }
    }
    private func granted(_ rule: Rule) -> Date? {
        guard let end = model.prefs.allowedUntil?[rule.id], end > model.now else { return nil }
        return end
    }
    private var visibleRules: [Rule] {
        model.prefs.rules.filter { model.running.contains($0.id) || granted($0) != nil || model.waiting.contains($0.key) }
    }
    private var rules: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("停问日的应用行为").font(.headline)
            Text("退出可能中断任务。恢复会重新打开应用，原会话不一定保留。").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                VStack(spacing: 9) {
                    ForEach(model.prefs.rules) { rule in
                        HStack {
                            Toggle(rule.title, isOn: Binding(get: { !model.prefs.ignored.contains(rule.id) }, set: { enabled in
                                if enabled { model.prefs.ignored.remove(rule.id) } else { model.prefs.ignored.insert(rule.id) }
                            })).lineLimit(1)
                            Spacer()
                            if rule.kind == .app {
                                Picker("停问日行为", selection: Binding(
                                    get: { model.prefs.quits(rule) },
                                    set: { model.prefs.setQuit($0, for: rule) }
                                )) {
                                    Text("只隐藏").tag(false)
                                    Text("退出并恢复").tag(true)
                                }.labelsHidden().frame(width: 112)
                                    .disabled(model.prefs.ignored.contains(rule.id))
                                    .accessibilityLabel(rule.title + " 的停问日行为")
                            } else {
                                Text("CLI · 仅提醒").font(.caption).foregroundStyle(.secondary)
                            }
                            if model.prefs.custom.contains(rule) {
                                Button {
                                    var prefs = model.prefs
                                    prefs.custom.removeAll { $0 == rule }
                                    prefs.ignored.remove(rule.id)
                                    prefs.allow(rule, for: nil)
                                    prefs.setQuit(false, for: rule)
                                    model.prefs = prefs
                                } label: { Image(systemName: "minus.circle") }.buttonStyle(.plain).help("移除")
                            }
                        }.help(rule.key)
                    }
                }.padding(.trailing, 8)
            }.frame(height: 150)
            Divider()
            HStack {
                TextField("终端进程名", text: $command).onSubmit(addCommand)
                Button("添加", action: addCommand)
                Button("选择 App…", action: addApp)
            }
            Text(error.isEmpty ? "仅匹配进程名，不读取命令参数。" : error)
                .foregroundStyle(error.isEmpty ? Color.secondary : Color.red).font(.caption)
        }
    }
    private func add(_ rule: Rule) {
        guard !model.prefs.rules.contains(where: { $0.id == rule.id }) else { error = "工具已在列表中"; return }
        model.prefs.custom.append(rule)
        error = ""
    }
    private func addCommand() {
        let key = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, !key.contains("/"), !key.contains(where: \.isWhitespace) else {
            error = "请输入进程名，例如 aider"; return
        }
        add(Rule(.cli,key,key))
        command = ""
    }
    private func addApp() {
        let picker = NSOpenPanel()
        picker.allowedContentTypes = [.application]
        picker.directoryURL = URL(fileURLWithPath: "/Applications")
        guard picker.runModal() == .OK, let url = picker.url else { return }
        guard let id = Bundle(url: url)?.bundleIdentifier else { error = "无法识别应用"; return }
        guard id != Bundle.main.bundleIdentifier, id != "com.apple.finder" else {
            error = "无法管理此应用"; return
        }
        add(Rule(.app,id,url.deletingPathExtension().lastPathComponent))
    }
}
