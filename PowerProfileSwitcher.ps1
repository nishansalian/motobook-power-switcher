Add-Type -AssemblyName PresentationFramework

$displayCode = @'
using System;
using System.Runtime.InteropServices;

public class DisplayHelper {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
    public struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string dmDeviceName;
        public short dmSpecVersion;
        public short dmDriverVersion;
        public short dmSize;
        public short dmDriverExtra;
        public int dmFields;
        public int dmPositionX;
        public int dmPositionY;
        public int dmDisplayOrientation;
        public int dmDisplayFixedOutput;
        public short dmColor;
        public short dmDuplex;
        public short dmYResolution;
        public short dmTTOption;
        public short dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel;
        public int dmPelsWidth;
        public int dmPelsHeight;
        public int dmDisplayFlags;
        public int dmDisplayFrequency;
        public int dmICMMethod;
        public int dmICMIntent;
        public int dmMediaType;
        public int dmDitherType;
        public int dmReserved1;
        public int dmReserved2;
        public int dmPanningWidth;
        public int dmPanningHeight;
    }

    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    public static extern bool EnumDisplaySettings(string lpszDeviceName, int iModeNum, ref DEVMODE lpDevMode);

    [DllImport("user32.dll", CharSet = CharSet.Ansi)]
    public static extern int ChangeDisplaySettings(ref DEVMODE lpDevMode, int dwFlags);

    const int ENUM_CURRENT_SETTINGS = -1;
    const int DM_DISPLAYFREQUENCY = 0x400000;
    const int CDS_UPDATEREGISTRY = 0x01;

    public static string SetRefreshRate(int targetHz) {
        DEVMODE dm = new DEVMODE();
        dm.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        if (!EnumDisplaySettings(null, ENUM_CURRENT_SETTINGS, ref dm)) {
            return "Failed to read display settings";
        }
        if (dm.dmDisplayFrequency == targetHz) {
            return targetHz + " Hz (already active)";
        }
        dm.dmDisplayFrequency = targetHz;
        dm.dmFields = DM_DISPLAYFREQUENCY;
        int res = ChangeDisplaySettings(ref dm, CDS_UPDATEREGISTRY);
        return res == 0 ? targetHz + " Hz" : "Failed (" + res + ")";
    }

    public static int GetRefreshRate() {
        DEVMODE dm = new DEVMODE();
        dm.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        if (EnumDisplaySettings(null, ENUM_CURRENT_SETTINGS, ref dm)) {
            return dm.dmDisplayFrequency;
        }
        return 0;
    }
}
'@

Add-Type -TypeDefinition $displayCode

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Power &amp; Refresh Rate Switcher" Height="310" Width="360"
        WindowStartupLocation="CenterScreen" ResizeMode="NoResize"
        Background="#1E1E2E" Foreground="#CDD6F4">
    <StackPanel Margin="20">
        <TextBlock Text="Power &amp; Display Profile" FontSize="18" FontWeight="Bold" Margin="0,0,0,6" HorizontalAlignment="Center"/>
        <TextBlock Name="StatusText" Text="Current: ..." FontSize="12" Foreground="#A6ADC8" Margin="0,0,0,18" HorizontalAlignment="Center"/>

        <Button Name="BtnMaxSaver" Content="Max Battery Saver (60 Hz + 50% CPU)" Height="42" Margin="0,0,0,10"
                Background="#313244" Foreground="#A6E3A1" FontSize="13" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>

        <Button Name="BtnMildSaver" Content="Mild Battery Saver (60 Hz + 80% CPU)" Height="42" Margin="0,0,0,10"
                Background="#313244" Foreground="#F9E2AF" FontSize="13" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>

        <Button Name="BtnPerf" Content="Full Performance Boost (120 Hz + 100% CPU)" Height="42" Margin="0,0,0,14"
                Background="#313244" Foreground="#F38BA8" FontSize="13" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand"/>

        <TextBlock Name="ResultText" Text="" FontSize="12" Foreground="#89B4FA" HorizontalAlignment="Center" TextWrapping="Wrap"/>
    </StackPanel>
</Window>
"@

$reader = (New-Object System.Xml.XmlNodeReader $xaml)
$window = [Windows.Markup.XamlReader]::Load($reader)

$statusText = $window.FindName("StatusText")
$resultText = $window.FindName("ResultText")
$btnMax = $window.FindName("BtnMaxSaver")
$btnMild = $window.FindName("BtnMildSaver")
$btnPerf = $window.FindName("BtnPerf")

$psGuid = "a1841308-3541-4fab-bc81-f71556f20b4a"
$balGuid = "381b4222-f694-41f0-9685-ff5bb260df2e"

function Update-Status {
    $hz = [DisplayHelper]::GetRefreshRate()
    $scheme = (powercfg /getactivescheme) -replace '.*\((.+)\).*', '$1'
    $statusText.Text = "Current: $scheme | ${hz} Hz"
}

$btnMax.Add_Click({
    powercfg /setdcvalueindex $psGuid SUB_PROCESSOR PROCTHROTTLEMAX 50 | Out-Null
    powercfg /setdcvalueindex $psGuid SUB_PROCESSOR PERFBOOSTMODE 0 | Out-Null
    powercfg /setactive $psGuid | Out-Null
    $hzRes = [DisplayHelper]::SetRefreshRate(60)
    $resultText.Text = "Applied Max Battery Saver ($hzRes)"
    Update-Status
})

$btnMild.Add_Click({
    powercfg /setdcvalueindex $psGuid SUB_PROCESSOR PROCTHROTTLEMAX 80 | Out-Null
    powercfg /setdcvalueindex $psGuid SUB_PROCESSOR PERFBOOSTMODE 0 | Out-Null
    powercfg /setactive $psGuid | Out-Null
    $hzRes = [DisplayHelper]::SetRefreshRate(60)
    $resultText.Text = "Applied Mild Battery Saver ($hzRes)"
    Update-Status
})

$btnPerf.Add_Click({
    powercfg /setdcvalueindex $balGuid SUB_PROCESSOR PROCTHROTTLEMAX 100 | Out-Null
    powercfg /setdcvalueindex $balGuid SUB_PROCESSOR PERFBOOSTMODE 2 | Out-Null
    powercfg /setactive $balGuid | Out-Null
    $hzRes = [DisplayHelper]::SetRefreshRate(120)
    $resultText.Text = "Applied Full Performance Boost ($hzRes)"
    Update-Status
})

Update-Status
$window.ShowDialog() | Out-Null
