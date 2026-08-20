import SwiftUI

/// Main screen: the house you've built, what it took, and the button to build more.
struct HomeView: View {
    @Bindable var store: LoanStore

    @State private var showingEdit = false
    @State private var showingWhatIf = false
    @State private var showingSchedule = false
    @State private var showingPayments = false
    @State private var showingLogPayment = false
    @State private var lastStage: BuildStage = .plot

    var body: some View {
        NavigationStack {
            if let summary = store.summary {
                content(summary)
                    .navigationTitle("Foundation")
                    .toolbar { toolbar }
                    .safeAreaInset(edge: .bottom) { logButton(summary) }
                    .sheet(isPresented: $showingLogPayment) {
                        LogPaymentView(summary: summary, onSave: { store.add($0) })
                    }
                    .sheet(isPresented: $showingPayments) {
                        PaymentsView(store: store, summary: summary)
                    }
                    .sheet(isPresented: $showingEdit) {
                        SetupView(existing: store.loan,
                                  onSave: { store.loan = $0; showingEdit = false },
                                  onCancel: { showingEdit = false })
                    }
                    .sheet(isPresented: $showingWhatIf) {
                        WhatIfView(store: store)
                    }
                    .sheet(isPresented: $showingSchedule) {
                        ScheduleView(summary: summary)
                    }
                    .onChange(of: summary.stage) { _, new in
                        guard new != lastStage else { return }
                        lastStage = new
                        #if os(iOS)
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        #endif
                    }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Payment history", systemImage: "list.bullet.rectangle") { showingPayments = true }
                Button("Planned schedule", systemImage: "calendar") { showingSchedule = true }
                Button("Edit loan", systemImage: "slider.horizontal.3") { showingEdit = true }
                Divider()
                Button("Start over", systemImage: "trash", role: .destructive) { store.reset() }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }

    private func content(_ s: LoanSummary) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                house(s)
                progress(s)
                if s.hasPayments { pace(s) }
                stats(s)
                recentPayments(s)
                whatIfCard(s)
            }
            .padding(.horizontal)
            .padding(.bottom, 12)
        }
    }

    // MARK: - Pieces

    private func house(_ s: LoanSummary) -> some View {
        VStack(spacing: 0) {
            HouseView(progress: s.displayedProgress)
                .frame(height: 260)
                .animation(.easeInOut(duration: 0.7), value: s.displayedProgress)

            VStack(spacing: 2) {
                Text(s.stage.title).font(.headline)
                Text(s.hasPayments ? s.stage.caption : "Log your first payment to break ground.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(.thinMaterial)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func progress(_ s: LoanSummary) -> some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(Fmt.percent(s.progress))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .accessibilityIdentifier("progressPercent")
                Text("built")
                    .foregroundStyle(.secondary)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Fmt.money(s.principalPaid))
                        .font(.subheadline.weight(.semibold)).monospacedDigit()
                    Text("of \(Fmt.money(s.loan.principal))")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            BuildProgressBar(baseline: s.progress, accelerated: s.displayedProgress)
        }
    }

    /// Ahead of, or behind, what the contract expected by now.
    private func pace(_ s: LoanSummary) -> some View {
        let ahead = s.aheadByMonths
        let behindPayments = s.missedPayments
        let isAhead = ahead > 0
        let text: String
        let icon: String
        let tint: Color

        if isAhead, let d = LoanSummary.duration(months: ahead) {
            text = "\(d) ahead of schedule"
            icon = "hare.fill"
            tint = .green
        } else if behindPayments > 0 {
            text = "\(behindPayments) payment\(behindPayments == 1 ? "" : "s") behind"
            icon = "exclamationmark.triangle.fill"
            tint = .orange
        } else {
            text = "Right on schedule"
            icon = "checkmark.circle.fill"
            tint = .secondary
        }

        return HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(tint)
            Text(text).font(.subheadline.weight(.medium))
            Spacer()
            Text(Fmt.money(abs(s.aheadByAmount)))
                .font(.caption).monospacedDigit().foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private func stats(_ s: LoanSummary) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatTile(label: "Balance left",
                     value: Fmt.money(s.balance),
                     caption: s.projection.stalls
                        ? "payment too small"
                        : "\(s.monthsRemaining ?? 0) payments to go")
            StatTile(label: "Monthly payment",
                     value: Fmt.moneyPrecise(s.totalMonthlyPayment),
                     caption: s.hasExtra ? "incl. \(Fmt.money(s.extraPayment)) extra" : "principal + interest")
            StatTile(label: "Paid off",
                     value: Fmt.monthYear(s.payoffDate),
                     caption: s.isPaidOff ? "done" : "at this pace")
            StatTile(label: "Interest paid",
                     value: Fmt.money(s.interestPaid),
                     caption: "of \(Fmt.money(s.lifetimeInterest)) lifetime",
                     tint: .orange)
        }
    }

    private func recentPayments(_ s: LoanSummary) -> some View {
        Group {
            if let last = s.ledger.applied.last {
                Button { showingPayments = true } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Last payment").font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(last.date.formatted(.dateTime.day().month(.abbreviated).year()))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        HStack(alignment: .firstTextBaseline) {
                            Text(Fmt.money(last.amount)).font(.title3.weight(.semibold)).monospacedDigit()
                            Spacer()
                            Text("\(Fmt.money(last.principal)) built the house")
                                .font(.caption).foregroundStyle(.green)
                        }
                        SplitBar(interest: last.interest, principal: max(last.principal, 0))
                        Text("\(s.ledger.applied.count) payments logged · tap to see all")
                            .font(.caption2).foregroundStyle(.tertiary)
                    }
                    .padding()
                    .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func whatIfCard(_ s: LoanSummary) -> some View {
        Button {
            showingWhatIf = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "hammer.fill")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Build it faster").font(.headline)
                    if let saved = s.timeSavedDescription {
                        Text("\(Fmt.money(s.extraPayment))/mo finishes it \(saved) sooner")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        Text("See what an extra payment would do")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .padding()
            .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    /// The primary action. Pinned to the bottom because it's what the app is for.
    private func logButton(_ s: LoanSummary) -> some View {
        Group {
            if s.isPaidOff {
                Label("Paid off — the house is yours", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            } else {
                Button {
                    showingLogPayment = true
                } label: {
                    Label("Log a payment", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .accessibilityIdentifier("logPaymentButton")
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 16))
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .background(.bar)
    }
}
