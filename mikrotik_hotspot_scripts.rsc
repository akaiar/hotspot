# MikroTik Hotspot Management Scripts
# These scripts can be imported and run directly on a MikroTik router

# Script 1: Show Active Hotspot Users with Byte Statistics
:global showActiveUsers do={
  :local activeUsers [/ip hotspot active find]
  :put "=== ACTIVE HOTSPOT USERS ==="
  :put "User\t\tIP Address\t\tMAC Address\t\tUptime\t\tBytes In\t\tBytes Out"
  :put "----\t\t----------\t\t-----------\t\t------\t\t--------\t---------"

  :foreach i in=$activeUsers do={
    :local user [/ip hotspot active get $i user]
    :local address [/ip hotspot active get $i address]
    :local macAddress [/ip hotspot active get $i mac-address]
    :local uptime [/ip hotspot active get $i uptime]
    :local bytesIn [/ip hotspot active get $i bytes-in]
    :local bytesOut [/ip hotspot active get $i bytes-out]
    
    :local formattedBytesIn [/tool print bytes=$bytesIn]
    :local formattedBytesOut [/tool print bytes=$bytesOut]
    
    :put ("$user\t\t$address\t\t$macAddress\t$uptime\t$formattedBytesIn\t$formattedBytesOut")
  }
}

# Script 2: Format bytes to human-readable format
:global formatBytes do={
  :param bytes
  :if ($bytes = 0) do={ :return "0 B" }
  :local unitIndex 0
  :local units [:toarray "B,KB,MB,GB,TB"]
  :while (($bytes >= 1024) and ($unitIndex < [:len $units] - 1)) do={
    :set bytes ($bytes / 1024)
    :set unitIndex ($unitIndex + 1)
  }
  :return ([:tonum $bytes] . " " . [:pick $units $unitIndex])
}

# Script 3: Get total bytes statistics for all active users
:global getTotalHotspotStats do={
  :local activeUsers [/ip hotspot active find]
  :local totalBytesIn 0
  :local totalBytesOut 0
  :local userCount [:len $activeUsers]
  
  :foreach i in=$activeUsers do={
    :set totalBytesIn ($totalBytesIn + [/ip hotspot active get $i bytes-in])
    :set totalBytesOut ($totalBytesOut + [/ip hotspot active get $i bytes-out])
  }
  
  :put ("Total Active Users: " . $userCount)
  :put ("Total Bytes In: [formatBytes bytes=$totalBytesIn]")
  :put ("Total Bytes Out: [formatBytes bytes=$totalBytesOut]")
  :put ("Combined Total: [formatBytes bytes=($totalBytesIn + $totalBytesOut)]")
  
  :return {
    "userCount"="$userCount";
    "totalBytesIn"="$totalBytesIn";
    "totalBytesOut"="$totalBytesOut";
  }
}

# Script 4: Export active users data in CSV format
:global exportActiveUsersCSV do={
  :local activeUsers [/ip hotspot active find]
  :local csvData "User,IP Address,MAC Address,Uptime,Bytes In,Bytes Out,Session Time Left\r\n"
  
  :foreach i in=$activeUsers do={
    :local user [/ip hotspot active get $i user]
    :local address [/ip hotspot active get $i address]
    :local macAddress [/ip hotspot active get $i mac-address]
    :local uptime [/ip hotspot active get $i uptime]
    :local bytesIn [/ip hotspot active get $i bytes-in]
    :local bytesOut [/ip hotspot active get $i bytes-out]
    :local sessionTimeLeft [/ip hotspot active get $i session-time-left]
    
    :set csvData ($csvData . "\"" . $user . "\",\"" . $address . "\",\"" . $macAddress . "\",\"" . $uptime . "\",\"" . $bytesIn . "\",\"" . $bytesOut . "\",\"" . $sessionTimeLeft . "\"\r\n")
  }
  
  # Save to file
  :local fileName ("hotspot_active_" . [/system clock get date] . ".csv")
  :execute script=":local f [/file find name=$fileName]; :if ([:len $f] > 0) do={ [/file remove $f] };" 
  /file set contents=$csvData name=$fileName
  
  :put ("Exported active users to: " . $fileName)
}

# Script 5: Create a periodic log of hotspot statistics
:global createHotspotStatsLog do={
  :local logName "hotspot-stats"
  :local stats [$getTotalHotspotStats]
  :local timestamp [/system clock get time]
  
  :log info ("Hotspot Stats - Time: $timestamp, Users: [get $stats userCount], Bytes In: [get $stats totalBytesIn], Bytes Out: [get $stats totalBytesOut]") prefix=$logName
}

# Script 6: User-specific statistics
:global getUserStats do={
  :param username
  :local userActive [/ip hotspot active find user=$username]
  
  :if ([:len $userActive] = 0) do={
    :put ("User $username is not currently active")
    :return ""
  }
  
  :local address [/ip hotspot active get $userActive address]
  :local macAddress [/ip hotspot active get $userActive mac-address]
  :local uptime [/ip hotspot active get $userActive uptime]
  :local bytesIn [/ip hotspot active get $userActive bytes-in]
  :local bytesOut [/ip hotspot active get $userActive bytes-out]
  :local sessionTimeLeft [/ip hotspot active get $userActive session-time-left]
  
  :put ("=== STATISTICS FOR USER: $username ===")
  :put ("IP Address: $address")
  :put ("MAC Address: $macAddress")
  :put ("Uptime: $uptime")
  :put ("Session Time Left: $sessionTimeLeft")
  :put ("Bytes In: [formatBytes bytes=$bytesIn]")
  :put ("Bytes Out: [formatBytes bytes=$bytesOut]")
  :put ("Total Traffic: [formatBytes bytes=($bytesIn + $bytesOut)]")
  
  :return {
    "address"="$address";
    "macAddress"="$macAddress";
    "uptime"="$uptime";
    "bytesIn"="$bytesIn";
    "bytesOut"="$bytesOut";
  }
}

# Script 7: Top bandwidth users
:global topBandwidthUsers do={
  :param limit
  :if ([:typeof $limit] != "num") do={ :set limit 5 }
  
  :local activeUsers [/ip hotspot active find]
  :local userList []
  
  # Collect user data
  :foreach i in=$activeUsers do={
    :local user [/ip hotspot active get $i user]
    :local bytesIn [/ip hotspot active get $i bytes-in]
    :local bytesOut [/ip hotspot active get $i bytes-out]
    :local totalBytes ($bytesIn + $bytesOut)
    
    :set userList ($userList, {
      "user"="$user";
      "bytesIn"="$bytesIn";
      "bytesOut"="$bytesOut";
      "totalBytes"="$totalBytes";
    })
  }
  
  # Sort by total bytes (descending)
  :for i from=0 to=([:len $userList] - 1) do={
    :for j from=($i + 1) to=([:len $userList] - 1) do={
      :if ([:tonum [get [:. $i] totalBytes]] < [:tonum [get [:. $j] totalBytes]]) do={
        :local temp $userList
        :set $temp ([:pick $userList $i])
        :set $userList ([:replace $userList $i [:. $j]])
        :set $userList ([:replace $userList $j $temp])
      }
    }
  }
  
  :put ("TOP $limit BANDWIDTH USERS")
  :put "Rank\tUser\t\t\tBytes In\t\tBytes Out\t\tTotal"
  :put "----\t----\t\t\t--------\t\t---------\t\t-----"
  
  :for i from=0 to=($limit - 1) do={
    :if ($i >= [:len $userList]) do={ :return }
    :local userData [:. $i]
    :local rank ($i + 1)
    :local user [get $userData user]
    :local bytesIn [get $userData bytesIn]
    :local bytesOut [get $userData bytesOut]
    :local totalBytes [get $userData totalBytes]
    
    :put ("$rank\t$user\t\t[formatBytes bytes=$bytesIn]\t\t[formatBytes bytes=$bytesOut]\t\t[formatBytes bytes=$totalBytes]")
  }
}

# Script 8: Monitor and alert for high bandwidth usage
:global setupBandwidthMonitor do={
  :param thresholdGB
  :if ([:typeof $thresholdGB] != "num") do={ :set thresholdGB 1 }
  
  :local thresholdBytes ($thresholdGB * 1024 * 1024 * 1024)
  :local activeUsers [/ip hotspot active find]
  
  :foreach i in=$activeUsers do={
    :local user [/ip hotspot active get $i user]
    :local bytesIn [/ip hotspot active get $i bytes-in]
    :local bytesOut [/ip hotspot active get $i bytes-out]
    :local totalBytes ($bytesIn + $bytesOut)
    
    :if ($totalBytes > $thresholdBytes) do={
      :local formattedTotal [formatBytes bytes=$totalBytes]
      :log warning ("High bandwidth usage detected - User: $user, Total: $formattedTotal")
      :put ("ALERT: High bandwidth usage by $user - $formattedTotal")
    }
  }
}

# Instructions for use:
# 1. Import this script into your MikroTik router
# 2. Run individual functions as needed:
#    - To see active users: /system script run showActiveUsers
#    - To get total stats: /system script run getTotalHotspotStats
#    - To get specific user stats: /system script run getUserStats params="username=testuser"
#    - To export to CSV: /system script run exportActiveUsersCSV
#    - To see top users: /system script run topBandwidthUsers params="limit=10"
#    - To monitor usage: /system script run setupBandwidthMonitor params="thresholdGB=5"