extends RefCounted

static func report(times,viewport):
	times.sort()
	var tail = times.slice(-ceili(times.size()*.01))
	print("frames ",times.size()," size ",viewport.size," scale ",viewport.scaling_3d_scale,
		" fps ",1000.0*times.size()/times.reduce(func(a,b):return a+b),
		" 1% low ",1000.0*tail.size()/tail.reduce(func(a,b):return a+b),
		" p50 ",times[ceili(times.size()*.50)-1]," p95 ",times[ceili(times.size()*.95)-1],
		" p99 ",times[ceili(times.size()*.99)-1]," max ",times[-1],
		" >16.67 ",times.filter(func(x):return x>16.67).size(),
		" >33.33 ",times.filter(func(x):return x>33.33).size(),
		" static peak ",OS.get_static_memory_peak_usage())
