import numpy as np
import pandas as pd


def prepare_copula_dataset(
    spx_path: str = r"C:\Users\jdkwe\Downloads\stats\spx.csv",
    oas_path: str = r"C:\Users\jdkwe\Downloads\stats\oas.csv",
    output_path: str = r"C:\Users\jdkwe\Downloads\stats\aligned_spx_credit_shocks.csv",
    start_date: str = "2005-12-30",  # one trading day before the sample, so the first change is on 3 Jan 2006
) -> pd.DataFrame:
    # 1. Load CSVs and parse dates
    df_spx = pd.read_csv(spx_path, parse_dates=["Date"])
    df_oas = pd.read_csv(oas_path, parse_dates=["Date"])

    # Standardize column naming. Expected: 'Date', 'spx' for SPX and 'Date', 'oas' for OAS
    # (the new oas.csv has the header 'OAS', which is renamed to 'oas' here)
    if "spx" not in df_spx.columns:
        val_col = [c for c in df_spx.columns if c.lower() != "date"][0]
        df_spx = df_spx.rename(columns={val_col: "spx"})

    if "oas" not in df_oas.columns:
        val_col = [c for c in df_oas.columns if c.lower() != "date"][0]
        df_oas = df_oas.rename(columns={val_col: "oas"})

    # 2. Coordinate Alignment via Inner Join
    # Keeps only dates where BOTH S&P 500 and HY OAS were actively traded/published
    df = pd.merge(
        df_spx[["Date", "spx"]],
        df_oas[["Date", "oas"]],
        on="Date",
        how="inner",
    )

    # 3. Sort chronologically and restrict to the sample period
    # (the OAS file starts in 2004, so earlier dates are dropped here)
    df = df.sort_values(by="Date").reset_index(drop=True)
    df = df[df["Date"] >= pd.Timestamp(start_date)].reset_index(drop=True)

    # Convert to numeric in case Bloomberg exported numbers as formatted strings
    df["spx"] = pd.to_numeric(df["spx"], errors="coerce")
    df["oas"] = pd.to_numeric(df["oas"], errors="coerce")
    df = df.dropna().reset_index(drop=True)

    # Sanity check: a genuine HY OAS in basis points should start around 300-400,
    # peak near 2,000 in late 2008 and end around 300 in late 2026
    peak = df.loc[df["oas"].idxmax()]
    print(f"OAS first value: {df['oas'].iloc[0]:.1f} bp ({df['Date'].iloc[0].date()})")
    print(f"OAS last value:  {df['oas'].iloc[-1]:.1f} bp ({df['Date'].iloc[-1].date()})")
    print(f"OAS peak:        {peak['oas']:.1f} bp ({peak['Date'].date()})\n")

    # 4. Daily continuously compounded equity returns, in percent:
    #    r_t^spx = 100 * ln(P_t^spx / P_{t-1}^spx)
    df["r_spx"] = 100 * np.log(df["spx"] / df["spx"].shift(1))

    # 5. Daily spread changes, in basis points:
    #    \Delta s_t = s_t^oas - s_{t-1}^oas
    df["delta_s"] = df["oas"] - df["oas"].shift(1)

    # 6. Sign-adjusted credit shocks:
    #    X_t^credit = - \Delta s_t
    #    (Spread widenings become negative realizations -> joint lower tail with SPX declines)
    df["X_credit"] = -df["delta_s"]

    # 7. Drop the very first row (t=0) which contains NaN due to the 1-day lag
    df_clean = df.dropna().reset_index(drop=True)

    # 8. Save aligned research CSV
    df_clean.to_csv(output_path, index=False)

    print(f"Successfully aligned and processed {len(df_clean)} trading days.")
    print(f"Sample: {df_clean['Date'].min().date()} to {df_clean['Date'].max().date()}")
    print(f"Output saved to: {output_path}")

    return df_clean


if __name__ == "__main__":
    df = prepare_copula_dataset()
    print("\nFirst 5 rows of transformed data:")
    print(df[["Date", "spx", "oas", "r_spx", "delta_s", "X_credit"]].head())
    print("\nSummary of X_credit (mean should be close to 0):")
    print(df["X_credit"].describe())
