module ApplicationHelper
  def format_duration(seconds)
    return "0분" if seconds.nil? || seconds == 0
    
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    
    if hours > 0
      "#{hours}시간 #{minutes}분"
    elsif minutes > 0
      "#{minutes}분"
    else
      "#{seconds}초"
    end
  end
  
  def time_ago_in_korean(time)
    return "" unless time
    
    seconds = Time.current - time
    
    case seconds
    when 0..59
      "방금"
    when 60..3599
      "#{(seconds / 60).to_i}분"
    when 3600..86399
      "#{(seconds / 3600).to_i}시간"
    when 86400..2591999
      "#{(seconds / 86400).to_i}일"
    else
      time.strftime("%Y-%m-%d")
    end
  end
end