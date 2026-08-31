import SwiftUI

struct MultiDietResultCard: View {
    let verdict: LocalDietEngine.Verdict
    var legacyExplanation: String? = nil
    var productName: String? = nil

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verdict.overallPass ? "Clear for your loop" : "Not a full match")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(verdict.overallPass ? DL.pass : DL.warn)
                        if let name = productName ?? optionalName, !name.isEmpty {
                            Text(name).font(.subheadline).foregroundStyle(DL.ink)
                        }
                    }
                    Spacer()
                    Image(systemName: verdict.overallPass ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(verdict.overallPass ? DL.pass : DL.danger)
                }

                if !verdict.hardFloorPass {
                    Label("Hard floor: \(verdict.hardFloorHits.joined(separator: ", "))", systemImage: "shield.slash")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DL.danger)
                }

                if let legacyExplanation, !legacyExplanation.isEmpty {
                    Text(legacyExplanation).font(.caption).foregroundStyle(DL.muted)
                }

                VStack(spacing: 8) {
                    ForEach(verdict.perPack) { pack in
                        HStack {
                            Image(systemName: pack.pass ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(pack.pass ? DL.pass : DL.danger)
                            Text(pack.displayName)
                                .foregroundStyle(DL.ink)
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            if let hits = Optional(pack.hits), !hits.isEmpty {
                                Text(hits.prefix(3).joined(separator: ", "))
                                    .font(.caption2)
                                    .foregroundStyle(DL.muted)
                                    .lineLimit(1)
                            } else if pack.pass {
                                Text("OK").font(.caption2.weight(.bold)).foregroundStyle(DL.pass)
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(pack.pass ? DL.pass.opacity(0.08) : DL.danger.opacity(0.08))
                        )
                    }
                }

                if !verdict.ingredients.isEmpty {
                    DisclosureGroup("Ingredients") {
                        Text(verdict.ingredients.joined(separator: ", "))
                            .font(.caption)
                            .foregroundStyle(DL.muted)
                    }
                    .tint(DL.accent)
                }
            }
        }
    }

    private var optionalName: String? {
        verdict.productName.isEmpty ? nil : verdict.productName
    }
}
