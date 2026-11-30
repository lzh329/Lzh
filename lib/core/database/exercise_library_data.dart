/// ExerciseDB 全量动作库（随包发布，v31 导入）
///
/// 格式：每行 `中文名\t英文名\texerciseId\t分类\t肌群`，用 \t 分隔是为了
/// 一行一条、diff 好看，也比 1462 个 Map 字面量省内存。
///
/// 中文名是「能完整翻译才用中文」：1500 条里只有 263 条约 18% 能干净地翻出来，
/// 剩下的复合动作硬翻会变成"辅助悬垂带甩腿提膝"这种读不懂的名字，
/// 不如保留英文原名 —— 至少搜索 `squat` 能搜到。
const String kCatalogLibraryRaw = '''
3/4 sit-up	3/4 sit-up	2gPfomN	strength	核心
45° side bend	45° side bend	Hy9D21L	strength	核心
all fours squad stretch	all fours squad stretch	LzX8YEz	stretch	腿部
alternate heel touchers	alternate heel touchers	qaZVsGk	strength	核心
alternate lateral pulldown	alternate lateral pulldown	4IKbhHV	strength	背部
Alternating Seated Dumbbell Shoulder Press	Alternating Seated Dumbbell Shoulder Press	q7qkONO	strength	肩部
ankle circles	ankle circles	uL9CsKm	strength	小腿
Archer Pull-Up	Archer Pull-Up	72BC5Za	strength	背部
archer push up	archer push up	A9qxk2F	strength	胸部
arm slingers hanging bent knee legs	arm slingers hanging bent knee legs	uWpxD4v	strength	核心
Arm Slingers Hanging Straight-Legs	Arm Slingers Hanging Straight-Legs	PXTIwgu	strength	核心
Arms Apart Circular Toe Touch	Arms Apart Circular Toe Touch	RtyAsy1	strength	腿部
Arms Overhead Full Sit-Up	Arms Overhead Full Sit-Up	NAkmgdx	strength	核心
辅助胸双杠臂屈伸跪姿	assisted chest dip (kneeling)	PAgTVaK	strength	胸部
assisted hanging knee raise	assisted hanging knee raise	03lzqwk	strength	核心
assisted hanging knee raise with throw down	assisted hanging knee raise with throw down	8K0w2yA	strength	核心
assisted lying calves stretch	assisted lying calves stretch	GxDwDX0	stretch	小腿
assisted lying glutes stretch	assisted lying glutes stretch	yn0LjwL	stretch	腿部
assisted lying gluteus and piriformis stretch	assisted lying gluteus and piriformis stretch	RQNVT10	stretch	腿部
assisted lying leg raise with throw down	assisted lying leg raise with throw down	VX5YKR5	strength	核心
assisted motion russian twist	assisted motion russian twist	r7cT9YD	strength	核心
Assisted Parallel Close-Grip Pull-Up	Assisted Parallel Close-Grip Pull-Up	vrhHa6D	strength	背部
assisted prone hamstring	assisted prone hamstring	fBnPpzd	strength	腿部
assisted prone lying quads stretch	assisted prone lying quads stretch	YUYAMEj	stretch	腿部
assisted prone rectus femoris stretch	assisted prone rectus femoris stretch	2Ryn564	stretch	核心
assisted pull-up	assisted pull-up	5ipN0iE	strength	背部
assisted seated pectoralis major stretch with stability ball	assisted seated pectoralis major stretch with stability ball	Aj9vWh7	stretch	胸部
Assisted Side-Lying Adductor Stretch	Assisted Side-Lying Adductor Stretch	hC6oYY5	stretch	腿部
assisted sit-up	assisted sit-up	aumB2IV	strength	核心
assisted standing chin-up	assisted standing chin-up	7OeHptV	strength	背部
assisted standing pull-up	assisted standing pull-up	f4xtKBj	strength	背部
assisted standing triceps extension (with towel)	assisted standing triceps extension (with towel)	7HcfMBP	strength	手臂
辅助肱三头肌双杠臂屈伸跪姿	assisted triceps dip (kneeling)	J60bN17	strength	手臂
assisted wide-grip chest dip (kneeling)	assisted wide-grip chest dip (kneeling)	PnZJIrk	strength	胸部
Astride Jumps	Astride Jumps	f9lVSSI	cardio	全身
back and forth step	back and forth step	fNGumX0	cardio	全身
back extension on exercise ball	back extension on exercise ball	qLpO4vV	strength	背部
back lever	back lever	GaSzzuh	strength	背部
back pec stretch	back pec stretch	chfnQnM	stretch	背部
backward jump	backward jump	SaDOwk7	strength	腿部
balance board	balance board	xAySMB0	strength	腿部
band alternating biceps curl	band alternating biceps curl	3omWx6P	strength	手臂
band alternating v-up	band alternating v-up	3pqGMQj	strength	核心
band assisted pull-up	band assisted pull-up	r1XNRYB	strength	背部
Band Assisted Wheel Rollout	Band Assisted Wheel Rollout	zhF9lW4	strength	核心
弹力带卧推推举	band bench press	khlHMqs	strength	胸部
band bent-over hip extension	band bent-over hip extension	wSScovH	strength	腿部
band bicycle crunch	band bicycle crunch	tZkGYZ9	strength	核心
band close-grip pulldown	band close-grip pulldown	DptumMx	strength	背部
band close-grip push-up	band close-grip push-up	ufaxB52	strength	手臂
band concentration curl	band concentration curl	kmVVAfu	strength	手臂
Band Fixed Back Close-Grip Pulldown	Band Fixed Back Close-Grip Pulldown	4LoWllp	strength	背部
band fixed back underhand pulldown	band fixed back underhand pulldown	ZH68exZ	strength	背部
band front lateral raise	band front lateral raise	sTg7iys	strength	肩部
弹力带前平举	band front raise	TFA88iB	strength	肩部
band hip lift	band hip lift	8IbNZwc	strength	腿部
Band Hip Thrusts On Knees	Band Hip Thrusts On Knees	Pjbc0Kt	strength	腿部
band horizontal pallof press	band horizontal pallof press	9pa4H5m	strength	核心
band jack knife sit-up	band jack knife sit-up	58rdhvL	strength	核心
Band Kneeling Single-Arm Pulldown	Band Kneeling Single-Arm Pulldown	JxrY9mC	strength	背部
band kneeling twisting crunch	band kneeling twisting crunch	225x2Vd	strength	核心
弹力带腿伸展	Band Leg Extension	Ul5OFSV	strength	腿部
band lying hip internal rotation	band lying hip internal rotation	vIICElP	strength	腿部
Band Lying Straight-Leg Raise	Band Lying Straight-Leg Raise	bbLR7fB	strength	核心
band pull through	band pull through	VtTbiP3	strength	腿部
band push sit-up	band push sit-up	PKlXuJW	strength	核心
弹力带反飞鸟	band reverse fly	sTfvVsG	strength	肩部
弹力带反腕弯举	band reverse wrist curl	Ezpnw9d	strength	前臂
弹力带坐姿肱二头肌弯举	Band Seated Biceps Curl	XFc3vpY	strength	手臂
弹力带坐姿胸推举	Band Seated Chest Press	4x5Okof	strength	胸部
Band Seated Hip Abduction	Band Seated Hip Abduction	0xDpB4L	strength	腿部
band seated hip internal rotation	band seated hip internal rotation	9gbyYKk	strength	腿部
弹力带坐姿肩推举	Band Seated Shoulder Press	hTLtkXL	strength	肩部
Band Seated Straight Back Row	Band Seated Straight Back Row	Nu7jqFE	strength	背部
弹力带坐姿转体	band seated twist	L68dTQj	strength	核心
弹力带肩推举	band shoulder press	peAeMR3	strength	肩部
弹力带耸肩	band shrug	trmte8s	strength	背部
弹力带侧肱三头肌伸展	band side triceps extension	obe5LMq	strength	手臂
弹力带单腿小腿平举	band single leg calf raise	9JprnPh	strength	小腿
弹力带单腿反小腿平举	band single leg reverse calf raise	QsSQWbf	strength	小腿
band single leg split squat	band single leg split squat	y8bYM8w	strength	腿部
Band Single-Arm Overhead Biceps Curl	Band Single-Arm Overhead Biceps Curl	UNAB8ak	strength	手臂
Band Single-Arm Single Leg Split Squat	Band Single-Arm Single Leg Split Squat	arsYEd3	strength	腿部
Band Single-Arm Standing Low Row	Band Single-Arm Standing Low Row	km0sQC0	strength	背部
Band Single-Arm Twisting Chest Press	Band Single-Arm Twisting Chest Press	c16nYGA	strength	胸部
Band Single-Arm Twisting Seated Row	Band Single-Arm Twisting Seated Row	DKBwJrL	strength	背部
弹力带深蹲	band squat	TUZLh71	strength	腿部
弹力带深蹲划船	band squat row	w1NOByi	strength	腿部
弹力带站姿卷腹	band standing crunch	Kzg30R7	strength	核心
band standing rear delt row	band standing rear delt row	tc5dYrf	strength	肩部
band standing twisting crunch	band standing twisting crunch	euq4pwp	strength	核心
band step-up	band step-up	d5bTEPV	strength	腿部
band stiff leg deadlift	band stiff leg deadlift	kuMiR2T	strength	腿部
band straight back stiff leg deadlift	band straight back stiff leg deadlift	lHeUULr	strength	腿部
Band Straight-Leg Deadlift	Band Straight-Leg Deadlift	KUaoUV8	strength	背部
band twisting overhead press	band twisting overhead press	u4bAmKp	strength	肩部
Band Two-Leg Calf Raise - (Band Under Both Legs)	Band Two-Leg Calf Raise - (Band Under Both Legs)	jl6uxZV	strength	小腿
band underhand pulldown	band underhand pulldown	0I5fUyn	strength	背部
band v-up	band v-up	H6ETwO9	strength	核心
band vertical pallof press	band vertical pallof press	G7PXMlT	strength	核心
弹力带腕弯举	band wrist curl	vUTfFHw	strength	前臂
band y-raise	band y-raise	aHDy5O5	strength	肩部
杠铃交替肱二头肌弯举	barbell alternate biceps curl	Yza7XrQ	strength	手臂
杠铃卧推前深蹲	barbell bench front squat	Y7YcmIJ	strength	腿部
杠铃卧推深蹲	barbell bench squat	W9pFVv1	strength	腿部
杠铃屈臂仰卧上拉	barbell bent arm pullover	cA9FuWG	strength	背部
barbell biceps curl (with arm blaster)	barbell biceps curl (with arm blaster)	aee2Fcj	strength	手臂
barbell clean and press	barbell clean and press	SGY8Zui	strength	腿部
barbell clean-grip front squat	barbell clean-grip front squat	qi996YS	strength	腿部
barbell close-grip bench press	barbell close-grip bench press	J6Dx1Mu	strength	手臂
杠铃弯举	barbell curl	25GPyDY	strength	手臂
杠铃下斜卧推推举	barbell decline bench press	GrO65fd	strength	胸部
杠铃下斜屈臂仰卧上拉	barbell decline bent arm pullover	hMEptv0	strength	背部
Barbell Decline Close-Grip To Skull Press	Barbell Decline Close-Grip To Skull Press	LMGXZn8	strength	手臂
杠铃下斜仰卧上拉	barbell decline pullover	9sgNE2O	strength	胸部
barbell decline wide-grip press	barbell decline wide-grip press	hl8DUh8	strength	胸部
barbell decline wide-grip pullover	barbell decline wide-grip pullover	Hj4FOCd	strength	背部
barbell drag curl	barbell drag curl	IENzBdA	strength	手臂
barbell floor calf raise	barbell floor calf raise	2IHEa2T	strength	小腿
杠铃前胸深蹲	barbell front chest squat	IeTIEqg	strength	腿部
杠铃前平举	barbell front raise	b2Uoz54	strength	肩部
barbell front raise and pullover	barbell front raise and pullover	33AzZeV	strength	胸部
杠铃前深蹲	barbell front squat	zG0zs85	strength	腿部
Barbell Full Squat	Barbell Full Squat	iYzB0Cz	strength	腿部
barbell full squat (back pov)	barbell full squat (back pov)	DhMl549	strength	腿部
barbell full zercher squat	barbell full zercher squat	vR1vold	strength	腿部
杠铃臀臀桥	barbell glute bridge	qKBpF7I	strength	腿部
Barbell Glute Bridge Two-Leg On Bench	Barbell Glute Bridge Two-Leg On Bench	qg2PGl6	strength	腿部
barbell good morning	barbell good morning	XlZ4lAC	strength	腿部
barbell guillotine bench press	barbell guillotine bench press	GXoaSgn	strength	胸部
barbell hack squat	barbell hack squat	5VCj6iH	strength	腿部
barbell high bar squat	barbell high bar squat	Gnfo4FM	strength	腿部
杠铃上斜卧推推举	barbell incline bench press	3TZduzM	strength	胸部
Barbell Incline Close-Grip Bench Press	Barbell Incline Close-Grip Bench Press	gx7s7uF	strength	手臂
barbell incline reverse-grip press	barbell incline reverse-grip press	641mIfk	strength	手臂
杠铃上斜划船	barbell incline row	dmgMp3n	strength	背部
杠铃上斜肩平举	barbell incline shoulder raise	xi0yckC	strength	胸部
barbell jefferson squat	barbell jefferson squat	pkSoCW9	strength	腿部
barbell jm bench press	barbell jm bench press	ZsiqXYa	strength	手臂
杠铃跳深蹲	barbell jump squat	1gFNTZV	strength	腿部
barbell lateral lunge	barbell lateral lunge	py1HSzx	strength	腿部
barbell low bar squat	barbell low bar squat	bTpEUcm	strength	腿部
杠铃箭步蹲	barbell lunge	t8iSghb	strength	腿部
Barbell Lying Back Of The Head Triceps Extension	Barbell Lying Back Of The Head Triceps Extension	OJFgZJ0	strength	手臂
barbell lying close-grip press	barbell lying close-grip press	EcaV7aL	strength	手臂
barbell lying close-grip triceps extension	barbell lying close-grip triceps extension	HJ63mSO	strength	手臂
杠铃俯卧伸展	barbell lying extension	EMpUwRI	strength	手臂
barbell lying lifting (on hip)	barbell lying lifting (on hip)	SNFfUff	strength	腿部
barbell lying preacher curl	barbell lying preacher curl	SYJ4Bkt	strength	手臂
杠铃俯卧肱三头肌伸展	barbell lying triceps extension	1TVoin7	strength	手臂
barbell lying triceps extension skull crusher	barbell lying triceps extension skull crusher	h8LFzo9	strength	手臂
barbell narrow stance squat	barbell narrow stance squat	elhhVgj	strength	腿部
barbell overhead squat	barbell overhead squat	gfk9kD4	strength	腿部
barbell palms down wrist curl over a bench	barbell palms down wrist curl over a bench	yzYH9pI	strength	前臂
barbell palms up wrist curl over a bench	barbell palms up wrist curl over a bench	SJAA2IQ	strength	前臂
barbell pendlay row	barbell pendlay row	r0z6xzQ	strength	背部
barbell pin presses	barbell pin presses	bndCa3Q	strength	手臂
barbell preacher curl	barbell preacher curl	qOgPVf6	strength	手臂
barbell press sit-up	barbell press sit-up	wnEscH8	strength	核心
barbell prone incline curl	barbell prone incline curl	Um8xUAc	strength	手臂
杠铃仰卧上拉	barbell pullover	i6LWjok	strength	背部
barbell pullover to press	barbell pullover to press	znLogoF	strength	背部
barbell rack pull	barbell rack pull	za9Ni4z	strength	腿部
barbell rear delt raise	barbell rear delt raise	Ln9iTbU	strength	肩部
barbell rear delt row	barbell rear delt row	S9zHIvU	strength	肩部
杠铃后箭步蹲	barbell rear lunge	62Nw60O	strength	腿部
barbell reverse close-grip bench press	barbell reverse close-grip bench press	YqJw82s	strength	手臂
杠铃反弯举	barbell reverse curl	xNrS20v	strength	手臂
barbell reverse preacher curl	barbell reverse preacher curl	4LIG9xr	strength	手臂
杠铃反腕弯举	barbell reverse wrist curl	LsZkfU6	strength	前臂
Barbell Reverse-Grip Bent Over Row	Barbell Reverse-Grip Bent Over Row	SzX3uzM	strength	背部
Barbell Reverse-Grip Decline Bench Press	Barbell Reverse-Grip Decline Bench Press	DotAgEF	strength	胸部
Barbell Reverse-Grip Incline Bench Press	Barbell Reverse-Grip Incline Bench Press	DU7I633	strength	胸部
Barbell Reverse-Grip Incline Bench Row	Barbell Reverse-Grip Incline Bench Row	8d8qJQI	strength	背部
Barbell Reverse-Grip Skullcrusher	Barbell Reverse-Grip Skullcrusher	yRLPCLu	strength	手臂
Barbell Rollout	Barbell Rollout	7M66AVi	strength	核心
Barbell Rollout From Bench	Barbell Rollout From Bench	Gxg9lDc	strength	核心
barbell romanian deadlift	barbell romanian deadlift	o6LqKKP	strength	腿部
杠铃坐姿交替腿平举	Barbell Seated Alternate Leg Raise	BCs0G2F	strength	核心
barbell seated behind head military press	barbell seated behind head military press	ngPpyRS	strength	肩部
barbell seated bradford rocky press	barbell seated bradford rocky press	0dCyly0	strength	肩部
杠铃坐姿小腿平举	barbell seated calf raise	ipvgBnC	strength	小腿
Barbell Seated Close-Grip Behind Neck Triceps Extension	Barbell Seated Close-Grip Behind Neck Triceps Extension	4CBIBOM	strength	手臂
barbell seated close-grip concentration curl	barbell seated close-grip concentration curl	1V1gj1u	strength	手臂
barbell seated good morning	barbell seated good morning	d960PgE	strength	腿部
barbell seated overhead press	barbell seated overhead press	kTbSH9h	strength	肩部
barbell seated overhead triceps extension	barbell seated overhead triceps extension	5uFK1xr	strength	手臂
杠铃坐姿转体	barbell seated twist	dFSNDOA	strength	核心
杠铃耸肩	barbell shrug	dG7tG5y	strength	背部
杠铃侧屈	barbell side bent	i4JkUaL	strength	核心
barbell side split squat	barbell side split squat	HUEqZ1y	strength	腿部
杠铃单腿硬拉	barbell single leg deadlift	gEyURal	strength	腿部
barbell single leg split squat	barbell single leg split squat	gGNQmVt	strength	腿部
Barbell Single-Arm Bent Over Row	Barbell Single-Arm Bent Over Row	Jsgsc27	strength	背部
Barbell Single-Arm Floor Press	Barbell Single-Arm Floor Press	vtusOWT	strength	手臂
Barbell Single-Arm Side Deadlift	Barbell Single-Arm Side Deadlift	2DxtqHL	strength	腿部
Barbell Single-Arm Snatch	Barbell Single-Arm Snatch	xHKN2s8	strength	肩部
Barbell Single-Leg Squat	Barbell Single-Leg Squat	uKyN64F	strength	腿部
barbell skier	barbell skier	4Leypho	strength	肩部
barbell speed squat	barbell speed squat	euI1BwR	strength	腿部
barbell split squat	barbell split squat	HBYyX94	strength	腿部
barbell squat (on knees)	barbell squat (on knees)	echClj7	strength	腿部
barbell squat jump step rear lunge	barbell squat jump step rear lunge	RYcV1kH	strength	腿部
Barbell Standing Ab Rollout	Barbell Standing Ab Rollout	xnInPfE	strength	核心
杠铃站姿背腕弯举	barbell standing back wrist curl	2qTvJAZ	strength	前臂
barbell standing bradford press	barbell standing bradford press	dCPESfR	strength	肩部
杠铃站姿小腿平举	barbell standing calf raise	8ozhUIZ	strength	小腿
Barbell Standing Close-Grip Curl	Barbell Standing Close-Grip Curl	4dUn2iv	strength	手臂
Barbell Standing Close-Grip Military Press	Barbell Standing Close-Grip Military Press	wdRZISl	strength	肩部
barbell standing concentration curl	barbell standing concentration curl	vsMcDi9	strength	手臂
barbell standing front raise over head	barbell standing front raise over head	S8mo30S	strength	肩部
杠铃站姿腿小腿平举	barbell standing leg calf raise	rGwhJ5o	strength	小腿
barbell standing overhead triceps extension	barbell standing overhead triceps extension	dZl9Q27	strength	手臂
Barbell Standing Reverse-Grip Curl	Barbell Standing Reverse-Grip Curl	AdxxqfF	strength	手臂
barbell standing rocking leg calf raise	barbell standing rocking leg calf raise	6HiHHe0	strength	小腿
杠铃站姿转体	barbell standing twist	yQe5HpE	strength	核心
Barbell Standing Wide-Grip Biceps Curl	Barbell Standing Wide-Grip Biceps Curl	faHKVkK	strength	手臂
barbell standing wide-grip curl	barbell standing wide-grip curl	NdIb5Z1	strength	手臂
barbell step-up	barbell step-up	Kxquu2E	strength	腿部
barbell stiff leg good morning	barbell stiff leg good morning	JrOHAZc	strength	腿部
Barbell Straight-Leg Deadlift	Barbell Straight-Leg Deadlift	hrVQWvE	strength	腿部
barbell sumo deadlift	barbell sumo deadlift	KgI0tqW	strength	腿部
barbell thruster	barbell thruster	f7Y9eDZ	strength	肩部
barbell upright row	barbell upright row	1oE78pm	strength	肩部
杠铃宽卧推推举	barbell wide bench press	JsKq9so	strength	胸部
Barbell Wide Reverse-Grip Bench Press	Barbell Wide Reverse-Grip Bench Press	3QgteDK	strength	胸部
杠铃宽深蹲	barbell wide squat	s7HX1BY	strength	腿部
barbell wide-grip upright row	barbell wide-grip upright row	RgJDRR1	strength	肩部
杠铃腕弯举	barbell wrist curl	6kSxYnw	strength	前臂
barbell zercher squat	barbell zercher squat	LSTChY9	strength	腿部
Battling Ropes	Battling Ropes	hVzPY5j	strength	肩部
bear crawl	bear crawl	0Yz8WdV	cardio	全身
behind head chest stretch	behind head chest stretch	QoHIhPl	stretch	胸部
bench dip (knees bent)	bench dip (knees bent)	RrLske5	strength	手臂
bench dip on floor	bench dip on floor	9RT8oQW	strength	手臂
卧推髋伸展	bench hip extension	u27Kcdz	strength	腿部
bench pull-ups	bench pull-ups	mExgrF9	strength	背部
屈膝俯卧转体	Bent Knee Lying Twist	6sYyrRX	strength	腿部
biceps leg concentration curl	biceps leg concentration curl	sJFIDIp	strength	手臂
biceps narrow pull-ups	biceps narrow pull-ups	50BETrz	strength	手臂
biceps pull-up	biceps pull-up	guT8YnS	strength	手臂
Bicycle Crunch	Bicycle Crunch	1ZFqTDN	strength	核心
body-up	body-up	U6G2gk9	strength	手臂
bodyweight drop jump squat	bodyweight drop jump squat	wfotm7S	strength	腿部
徒手上斜侧平板支撑	bodyweight incline side plank	5VXmnV5	strength	核心
徒手跪姿肱三头肌伸展	bodyweight kneeling triceps extension	s0HKO2I	strength	手臂
Bodyweight Side-Lying Biceps Curl	Bodyweight Side-Lying Biceps Curl	gscGLOU	strength	手臂
bodyweight squatting row	bodyweight squatting row	3xK09Sk	strength	背部
bodyweight squatting row (with towel)	bodyweight squatting row (with towel)	BReCuOn	strength	背部
徒手站姿小腿平举	bodyweight standing calf raise	bJYHBIN	strength	小腿
bodyweight standing close-grip row	bodyweight standing close-grip row	tig3PXb	strength	背部
徒手站姿划船	bodyweight standing row	wd4ds3s	strength	背部
bodyweight standing row (with towel)	bodyweight standing row (with towel)	uTv34oq	strength	背部
Bodyweight Standing Single-Arm Row	Bodyweight Standing Single-Arm Row	xbkPfaw	strength	背部
Bodyweight Standing Single-Arm Row (With Towel)	Bodyweight Standing Single-Arm Row (With Towel)	O4oIqQD	strength	背部
bottoms-up	bottoms-up	CI6baTY	strength	核心
Box Jump Down With Single-Leg Stabilization	Box Jump Down With Single-Leg Stabilization	iPm26QU	strength	小腿
bridge - mountain climber (cross body)	bridge - mountain climber (cross body)	9c6T1YX	strength	核心
butt-ups	butt-ups	qcNN2FN	strength	核心
butterfly yoga pose	butterfly yoga pose	bWlZvXh	stretch	腿部
绳索交替肩推举	cable alternate shoulder press	KHPZL0b	strength	肩部
绳索交替肱三头肌伸展	cable alternate triceps extension	Gchi5Tr	strength	手臂
cable assisted inverse leg curl	cable assisted inverse leg curl	zHEpuuc	strength	腿部
cable bar lateral pulldown	cable bar lateral pulldown	eYnzaCm	strength	背部
绳索卧推推举	cable bench press	7xI5MXA	strength	胸部
Cable Close-Grip Curl	Cable Close-Grip Curl	BCGQ6J5	strength	手臂
cable concentration curl	cable concentration curl	8yBgwBS	strength	手臂
cable concentration extension (on knee)	cable concentration extension (on knee)	Db7eEgw	strength	手臂
Cable Crossover Lateral Pulldown	Cable Crossover Lateral Pulldown	OQ1otBN	strength	背部
绳索交叉反飞鸟	Cable Crossover Reverse Fly	aqvSOQE	strength	肩部
绳索弯举	cable curl	G08RZcQ	strength	手臂
绳索硬拉	cable deadlift	eGDudUV	strength	腿部
绳索下斜飞鸟	cable decline fly	7saC5zz	strength	胸部
绳索下斜推举	cable decline press	2Pya1cP	strength	胸部
cable decline seated wide-grip row	cable decline seated wide-grip row	kesXOpB	strength	背部
Cable Decline Single-Arm Press	Cable Decline Single-Arm Press	KHGNa16	strength	胸部
cable drag curl	cable drag curl	dXz8zjF	strength	手臂
cable floor seated wide-grip row	cable floor seated wide-grip row	veXwo0D	strength	背部
cable forward raise	cable forward raise	hvHhCv8	strength	肩部
绳索前平举	cable front raise	u2X71Np	strength	肩部
绳索前肩平举	cable front shoulder raise	mTT3KLn	strength	肩部
cable hammer curl (with rope)	cable hammer curl (with rope)	HPlPoQA	strength	手臂
Cable High Pulley Overhead Triceps Extension	Cable High Pulley Overhead Triceps Extension	1xHyxys	strength	手臂
绳索高划船跪姿	cable high row (kneeling)	N6dZN2I	strength	背部
cable hip adduction	cable hip adduction	hBGWILP	strength	腿部
绳索上斜卧推推举	cable incline bench press	Vh0GsK4	strength	胸部
绳索上斜卧推划船	cable incline bench row	dAJscVq	strength	背部
绳索上斜飞鸟	cable incline fly	drfGhTV	strength	胸部
cable incline fly (on stability ball)	cable incline fly (on stability ball)	27NNGFr	strength	胸部
绳索上斜下压	cable incline pushdown	1PK5Uo3	strength	背部
绳索上斜肱三头肌伸展	cable incline triceps extension	Hx1WC8I	strength	手臂
cable judo flip	cable judo flip	IxsFgRT	strength	核心
绳索后踢	cable kickback	HEJ6DIX	strength	手臂
绳索跪姿卷腹	cable kneeling crunch	CUmLRTA	strength	核心
Cable Kneeling Rear Delt Row (With Rope)	Cable Kneeling Rear Delt Row (With Rope)	eZ79rbI	strength	肩部
绳索跪姿肱三头肌伸展	cable kneeling triceps extension	KWdF2JI	strength	手臂
cable lat pulldown full range of motion	cable lat pulldown full range of motion	LEprlgG	strength	背部
cable lateral pulldown (with rope attachment)	cable lateral pulldown (with rope attachment)	CuaWCmC	strength	背部
cable lateral pulldown with v-bar	cable lateral pulldown with v-bar	4c9BhzB	strength	背部
cable lateral raise	cable lateral raise	goJ6ezq	strength	肩部
绳索低飞鸟	cable low fly	FVmZVhk	strength	胸部
绳索低坐姿划船	cable low seated row	hvV79Si	strength	背部
绳索俯卧肱二头肌弯举	Cable Lying Biceps Curl	otqIxU4	strength	手臂
cable lying close-grip curl	cable lying close-grip curl	61GrD55	strength	手臂
cable lying extension pullover (with rope attachment)	cable lying extension pullover (with rope attachment)	Q2Eu1Ax	strength	背部
绳索俯卧飞鸟	cable lying fly	lJJ7Yq8	strength	胸部
绳索俯卧肱三头肌伸展	cable lying triceps extension	uxJcFUU	strength	手臂
cable middle fly	cable middle fly	xLYSdtg	strength	胸部
cable overhead curl	cable overhead curl	wDUqY2u	strength	手臂
cable overhead curl on exercise ball	cable overhead curl on exercise ball	ioTf098	strength	手臂
cable overhead triceps extension (rope attachment)	cable overhead triceps extension (rope attachment)	2IxROQ1	strength	手臂
cable palm rotational row	cable palm rotational row	9fCHfSc	strength	背部
cable preacher curl	cable preacher curl	P2lNrGL	strength	手臂
cable press on exercise ball	cable press on exercise ball	vAwm6rK	strength	胸部
cable pull through (with rope)	cable pull through (with rope)	OM46QHm	strength	腿部
绳索下拉	cable pulldown	RVwzP10	strength	背部
cable pulldown (pro lat bar)	cable pulldown (pro lat bar)	0MlxeMn	strength	背部
绳索下拉肱二头肌弯举	Cable Pulldown Biceps Curl	QTXKWPh	strength	手臂
绳索下压	cable pushdown	3ZflifB	strength	手臂
cable pushdown (straight arm)	cable pushdown (straight arm)	PskORrA	strength	背部
cable rear delt row (stirrups)	cable rear delt row (stirrups)	yUdIGNs	strength	肩部
cable rear delt row (with rope)	cable rear delt row (with rope)	wqNPGCg	strength	肩部
cable rear drive	cable rear drive	c3QQLPi	strength	手臂
绳索后下拉	cable rear pulldown	SpsOSXk	strength	背部
绳索反卷腹	cable reverse crunch	RqOtqD7	strength	核心
绳索反弯举	cable reverse curl	eOG0r6v	strength	手臂
cable reverse preacher curl	cable reverse preacher curl	IwX5NqK	strength	手臂
Cable Reverse Single-Arm Curl	Cable Reverse Single-Arm Curl	gVlnLIJ	strength	手臂
绳索反腕弯举	cable reverse wrist curl	eYmsEPR	strength	前臂
cable reverse-grip pushdown	cable reverse-grip pushdown	VjYliFZ	strength	手臂
cable reverse-grip straight back seated high row	cable reverse-grip straight back seated high row	PNtsX17	strength	背部
Cable Reverse-Grip Triceps Pushdown (Sz-Bar) (With Arm Blaster)	Cable Reverse-Grip Triceps Pushdown (Sz-Bar) (With Arm Blaster)	ThKP69G	strength	手臂
绳索绳交叉坐姿划船	cable rope crossover seated row	UFGF6gk	strength	背部
cable rope elevated seated row	cable rope elevated seated row	c8oybX6	strength	背部
绳索绳伸展上斜卧推划船	cable rope extension incline bench row	MgKwAAo	strength	背部
cable rope hammer preacher curl	cable rope hammer preacher curl	PcPe0P5	strength	手臂
Cable Rope High Pulley Overhead Triceps Extension	Cable Rope High Pulley Overhead Triceps Extension	NN8nSNT	strength	手臂
绳索绳上斜肱三头肌伸展	Cable Rope Incline Triceps Extension	vNPJbDA	strength	手臂
Cable Rope Lying On Floor Triceps Extension	Cable Rope Lying On Floor Triceps Extension	U3ffHlY	strength	手臂
绳索绳坐姿划船	cable rope seated row	SJqRxOt	strength	背部
cable russian twists (on stability ball)	cable russian twists (on stability ball)	d9Xaxq6	strength	核心
绳索坐姿胸推举	cable seated chest press	nIR4Rwl	strength	胸部
绳索坐姿卷腹	cable seated crunch	8xUv4J7	strength	核心
绳索坐姿弯举	cable seated curl	8oYqOt9	strength	手臂
cable seated high row (v-bar)	cable seated high row (v-bar)	pwt0pnM	strength	背部
cable seated overhead curl	cable seated overhead curl	DpWMFP5	strength	手臂
cable seated rear lateral raise	cable seated rear lateral raise	x825CZm	strength	肩部
绳索坐姿划船	cable seated row	A3P4O0R	strength	背部
cable seated shoulder internal rotation	cable seated shoulder internal rotation	YPoVrBi	strength	肩部
Cable Seated Single-Arm Alternate Row	Cable Seated Single-Arm Alternate Row	vpp9Ku2	strength	背部
Cable Seated Single-Arm Concentration Curl	Cable Seated Single-Arm Concentration Curl	rZ80Gbp	strength	手臂
绳索坐姿转体	cable seated twist	UEjSrKI	strength	核心
cable seated wide-grip row	cable seated wide-grip row	qcY50ZD	strength	背部
绳索肩推举	cable shoulder press	PzQanLE	strength	肩部
绳索耸肩	cable shrug	Eg98Ft9	strength	背部
cable side bend	cable side bend	UOphC6N	strength	核心
cable side bend crunch (bosu ball)	cable side bend crunch (bosu ball)	qatbkEd	strength	核心
绳索侧卷腹	cable side crunch	q2ADGqV	strength	核心
Cable Single-Arm Bent Over Row	Cable Single-Arm Bent Over Row	EIsE3u8	strength	背部
Cable Single-Arm Curl	Cable Single-Arm Curl	YTur5nR	strength	手臂
Cable Single-Arm Decline Chest Fly	Cable Single-Arm Decline Chest Fly	w4dLzSx	strength	胸部
Cable Single-Arm Fly On Exercise Ball	Cable Single-Arm Fly On Exercise Ball	hHy8tQG	strength	胸部
Cable Single-Arm Incline Fly On Exercise Ball	Cable Single-Arm Incline Fly On Exercise Ball	P14Dz9D	strength	胸部
Cable Single-Arm Incline Press	Cable Single-Arm Incline Press	GKEH6jj	strength	胸部
Cable Single-Arm Incline Press On Exercise Ball	Cable Single-Arm Incline Press On Exercise Ball	6t00BsF	strength	胸部
Cable Single-Arm Lateral Raise	Cable Single-Arm Lateral Raise	myJeTAe	strength	肩部
Cable Single-Arm Preacher Curl	Cable Single-Arm Preacher Curl	eHBlPsa	strength	手臂
Cable Single-Arm Press On Exercise Ball	Cable Single-Arm Press On Exercise Ball	MKIelrR	strength	胸部
Cable Single-Arm Pulldown	Cable Single-Arm Pulldown	U5INZY6	strength	背部
Cable Single-Arm Reverse Preacher Curl	Cable Single-Arm Reverse Preacher Curl	ZXnjcOQ	strength	手臂
Cable Single-Arm Straight Back High Row (Kneeling)	Cable Single-Arm Straight Back High Row (Kneeling)	WrYPP2g	strength	背部
Cable Single-Arm Triceps Pushdown	Cable Single-Arm Triceps Pushdown	qRZ5S1N	strength	手臂
cable squat row (with rope attachment)	cable squat row (with rope attachment)	f7fnAIB	strength	背部
cable squatting curl	cable squatting curl	3XFdb1Z	strength	手臂
绳索站姿背腕弯举	cable standing back wrist curl	VhX2JdE	strength	前臂
绳索站姿小腿平举	cable standing calf raise	yl2IYyy	strength	小腿
绳索站姿交叉高反飞鸟	Cable Standing Crossover High Reverse Fly	P5p0j8B	strength	肩部
绳索站姿卷腹	cable standing crunch	jpgqxiS	strength	核心
cable standing crunch (with rope attachment)	cable standing crunch (with rope attachment)	8gQo5Ss	strength	核心
绳索站姿飞鸟	cable standing fly	Pr9Rhf4	strength	胸部
绳索站姿髋伸展	cable standing hip extension	Kpajagk	strength	腿部
cable standing inner curl	cable standing inner curl	YwnI4ja	strength	手臂
cable standing lift	cable standing lift	qFpAkpP	strength	核心
绳索站姿下拉带绳	cable standing pulldown (with rope)	CvPn9WV	strength	手臂
cable standing rear delt row (with rope)	cable standing rear delt row (with rope)	ZfyAGhK	strength	肩部
Cable Standing Reverse-Grip Single-Arm Overhead Triceps Extension	Cable Standing Reverse-Grip Single-Arm Overhead Triceps Extension	i11JWU7	strength	手臂
cable standing row (v-bar)	cable standing row (v-bar)	4f8RXP8	strength	背部
cable standing shoulder external rotation	cable standing shoulder external rotation	FWdVhcW	strength	肩部
Cable Standing Single-Arm Triceps Extension	Cable Standing Single-Arm Triceps Extension	qU8bYp7	strength	手臂
Cable Standing Single-Leg Calf Raise	Cable Standing Single-Leg Calf Raise	fgc9Xdl	strength	小腿
cable standing twist row (v-bar)	cable standing twist row (v-bar)	JOZhu2h	strength	背部
cable standing up straight crossovers	cable standing up straight crossovers	UKWTJWR	strength	胸部
cable straight arm pulldown	cable straight arm pulldown	x69MAlq	strength	背部
cable straight arm pulldown (with rope)	cable straight arm pulldown (with rope)	DT14T9T	strength	背部
cable straight back seated row	cable straight back seated row	Tq6gbK6	strength	背部
cable supine reverse fly	cable supine reverse fly	PQcUlDi	strength	肩部
cable thibaudeau kayak row	cable thibaudeau kayak row	ZgwWBoC	strength	背部
cable triceps pushdown (v-bar)	cable triceps pushdown (v-bar)	9tvVVM9	strength	手臂
cable triceps pushdown (v-bar) (with arm blaster)	cable triceps pushdown (v-bar) (with arm blaster)	OxJk1fg	strength	手臂
cable tuck reverse crunch	cable tuck reverse crunch	TXtXc84	strength	核心
绳索转体	cable twist	aVs3BR3	strength	核心
cable twist (up-down)	cable twist (up-down)	fhZQPlV	strength	核心
cable twisting pull	cable twisting pull	3nvEbbF	strength	背部
Cable Two-Arm Curl On Incline Bench	Cable Two-Arm Curl On Incline Bench	H9y3Dkr	strength	手臂
Cable Two-Arm Triceps Kickback	Cable Two-Arm Triceps Kickback	vvNjDJS	strength	手臂
cable underhand pulldown	cable underhand pulldown	xBYcQHj	strength	背部
cable upper chest crossovers	cable upper chest crossovers	j7XMAyn	strength	胸部
cable upper row	cable upper row	PQStVXH	strength	背部
cable upright row	cable upright row	cALKspW	strength	肩部
Cable Wide-Grip Rear Pulldown Behind Neck	Cable Wide-Grip Rear Pulldown Behind Neck	CmEr4pM	strength	背部
绳索腕弯举	cable wrist curl	LrV4s90	strength	前臂
calf push stretch with hands against wall	calf push stretch with hands against wall	PzNxakt	stretch	小腿
calf stretch with hands against wall	calf stretch with hands against wall	m0tCHqc	stretch	小腿
小腿拉伸带绳	calf stretch with rope	1LVFcEn	stretch	小腿
cambered bar lying row	cambered bar lying row	R5swFnc	strength	背部
Captains Chair Straight-Leg Raise	Captains Chair Straight-Leg Raise	weoDEpH	strength	核心
chair leg extended stretch	chair leg extended stretch	fF6GKVh	stretch	腿部
chest and front of shoulder stretch	chest and front of shoulder stretch	iDGtjyi	stretch	胸部
胸双杠臂屈伸	chest dip	9WTm7dq	strength	胸部
chest dip (on dip-pull-up cage)	chest dip (on dip-pull-up cage)	XgWyAiA	strength	胸部
chest dip on straight bar	chest dip on straight bar	LQFOrMn	strength	胸部
chest stretch with exercise ball	chest stretch with exercise ball	W1p7BND	stretch	胸部
Chest Tap Push-Up	Chest Tap Push-Up	7E06s6d	strength	胸部
chin-up	chin-up	dVeWXf2	strength	背部
chin-ups (narrow parallel grip)	chin-ups (narrow parallel grip)	G70mEAJ	strength	背部
circles knee stretch	circles knee stretch	X7jbxra	stretch	小腿
clap push up	clap push up	wigSg76	strength	胸部
clock push-up	clock push-up	CMAxnsG	strength	胸部
Close-Grip Chin-Up	Close-Grip Chin-Up	VnfUNW7	strength	背部
close-grip push-up	close-grip push-up	VsopqcV	strength	手臂
close-grip push-up (on knees)	close-grip push-up (on knees)	v3vLFW0	strength	手臂
cocoons	cocoons	7i4msxz	strength	核心
crab twist toe touch	crab twist toe touch	xgsGFVM	strength	核心
cross body crunch	cross body crunch	rbu5UUb	strength	核心
crunch (hands overhead)	crunch (hands overhead)	kjJ3VoQ	strength	核心
crunch (on stability ball)	crunch (on stability ball)	MCUhf1F	strength	核心
crunch (on stability ball, arms straight)	crunch (on stability ball, arms straight)	Sn8wxAI	strength	核心
curl-up	curl-up	g2oKspu	strength	核心
curtsey squat	curtsey squat	gUjqdei	strength	腿部
cycle cross trainer	cycle cross trainer	XSCHmiI	cardio	全身
dead bug	dead bug	iny3m5y	strength	核心
下斜卷腹	decline crunch	9Ap7miY	strength	核心
decline push-up	decline push-up	i5cEhka	strength	胸部
decline sit-up	decline sit-up	QLL2gdc	strength	核心
deep push up	deep push up	vptOQ4N	strength	胸部
donkey calf raise	donkey calf raise	u5ESqzH	strength	小腿
drop push up	drop push up	Q497lAE	strength	胸部
哑铃交替肱二头肌弯举	dumbbell alternate biceps curl	BU15nH4	strength	手臂
dumbbell alternate biceps curl (with arm blaster)	dumbbell alternate biceps curl (with arm blaster)	CfKsRbG	strength	手臂
dumbbell alternate hammer preacher curl	dumbbell alternate hammer preacher curl	fy7Tgy4	strength	手臂
dumbbell alternate preacher curl	dumbbell alternate preacher curl	NlfIbzq	strength	手臂
dumbbell alternate seated hammer curl	dumbbell alternate seated hammer curl	6em2Dxj	strength	手臂
哑铃交替侧推举	dumbbell alternate side press	izMnLqz	strength	肩部
Dumbbell Alternating Biceps Curl With Leg Raised On Exercise Ball	Dumbbell Alternating Biceps Curl With Leg Raised On Exercise Ball	Zwiw7XR	strength	手臂
Dumbbell Alternating Seated Biceps Curl On Exercise Ball	Dumbbell Alternating Seated Biceps Curl On Exercise Ball	J74XlNf	strength	手臂
dumbbell arnold press	dumbbell arnold press	eOrFCnx	strength	肩部
dumbbell around pullover	dumbbell around pullover	vi8EhoE	strength	胸部
哑铃卧推推举	dumbbell bench press	SpYC0Kp	strength	胸部
哑铃卧推坐姿推举	dumbbell bench seated press	3d7wHyd	strength	肩部
哑铃卧推深蹲	dumbbell bench squat	mnzcrIB	strength	腿部
哑铃屈越划船	dumbbell bent over row	BJ0Hz5L	strength	背部
dumbbell biceps curl (with arm blaster)	dumbbell biceps curl (with arm blaster)	nlJsbkW	strength	手臂
Dumbbell Biceps Curl Lunge With Bowling Motion	Dumbbell Biceps Curl Lunge With Bowling Motion	1VpF8db	strength	手臂
Dumbbell Biceps Curl On Exercise Ball With Leg Raised	Dumbbell Biceps Curl On Exercise Ball With Leg Raised	2NImIAG	strength	手臂
哑铃肱二头肌弯举反	dumbbell biceps curl reverse	nFc4FyV	strength	手臂
哑铃肱二头肌弯举深蹲	dumbbell biceps curl squat	niXESDw	strength	手臂
dumbbell biceps curl v sit on bosu ball	dumbbell biceps curl v sit on bosu ball	H1XAdpk	strength	手臂
Dumbbell Biceps Curl With Stork Stance	Dumbbell Biceps Curl With Stork Stance	uSkDMYl	strength	手臂
dumbbell burpee	dumbbell burpee	0JtKWum	cardio	全身
dumbbell clean	dumbbell clean	7Hg55JG	strength	腿部
Dumbbell Close-Grip Press	Dumbbell Close-Grip Press	7jGOBF3	strength	手臂
dumbbell concentration curl	dumbbell concentration curl	gvsWLQw	strength	手臂
dumbbell contralateral forward lunge	dumbbell contralateral forward lunge	ecl28tP	strength	腿部
dumbbell cross body hammer curl	dumbbell cross body hammer curl	HDYiZcY	strength	手臂
dumbbell cuban press	dumbbell cuban press	BqgCRif	strength	肩部
哑铃硬拉	dumbbell deadlift	nUwVh7b	strength	腿部
哑铃下斜卧推推举	dumbbell decline bench press	DwhEmmE	strength	胸部
哑铃下斜飞鸟	dumbbell decline fly	xXm4nYq	strength	胸部
dumbbell decline hammer press	dumbbell decline hammer press	1qrWgZ2	strength	胸部
哑铃下斜耸肩	dumbbell decline shrug	bRlbdjK	strength	背部
Dumbbell Decline Single-Arm Fly	Dumbbell Decline Single-Arm Fly	NL6YBwN	strength	胸部
Dumbbell Decline Single-Arm Hammer Press	Dumbbell Decline Single-Arm Hammer Press	SHUMp5H	strength	手臂
哑铃下斜肱三头肌伸展	dumbbell decline triceps extension	OTgkHwR	strength	手臂
哑铃下斜转体飞鸟	dumbbell decline twist fly	reFHapa	strength	胸部
dumbbell finger curls	dumbbell finger curls	mtXengz	strength	前臂
dumbbell fly on exercise ball	dumbbell fly on exercise ball	Lt3iWnf	strength	胸部
dumbbell forward lunge triceps extension	dumbbell forward lunge triceps extension	XalXcvM	strength	手臂
哑铃前平举	dumbbell front raise	3eGE2JC	strength	肩部
dumbbell full can lateral raise	dumbbell full can lateral raise	AQ0mC4Y	strength	肩部
dumbbell goblet squat	dumbbell goblet squat	yn8yg1r	strength	腿部
dumbbell hammer curl	dumbbell hammer curl	2NpxjC1	strength	手臂
dumbbell hammer curl on exercise ball	dumbbell hammer curl on exercise ball	fY68AyX	strength	手臂
dumbbell hammer curls (with arm blaster)	dumbbell hammer curls (with arm blaster)	GNhAeJ0	strength	手臂
哑铃高弯举	dumbbell high curl	qAmNMJY	strength	手臂
哑铃上斜交替推举	dumbbell incline alternate press	TVdivgY	strength	胸部
哑铃上斜卧推推举	Dumbbell Incline Bench Press	B3Rxp6L	strength	胸部
哑铃上斜肱二头肌弯举	dumbbell incline biceps curl	F3xgbjF	strength	手臂
哑铃上斜弯举	dumbbell incline curl	ae9UoXQ	strength	手臂
哑铃上斜飞鸟	dumbbell incline fly	ESOd5Pl	strength	胸部
dumbbell incline fly on exercise ball	dumbbell incline fly on exercise ball	HYe1ZqR	strength	胸部
dumbbell incline hammer curl	dumbbell incline hammer curl	ByX0WxV	strength	手臂
dumbbell incline hammer press	dumbbell incline hammer press	PG1kcIb	strength	胸部
dumbbell incline hammer press on exercise ball	dumbbell incline hammer press on exercise ball	wkgnGfb	strength	手臂
dumbbell incline inner biceps curl	dumbbell incline inner biceps curl	LCtQPn8	strength	手臂
dumbbell incline palm-in press	dumbbell incline palm-in press	OVLmUuL	strength	胸部
dumbbell incline press on exercise ball	dumbbell incline press on exercise ball	bfiHMpI	strength	胸部
哑铃上斜平举	dumbbell incline raise	nxW6BkN	strength	肩部
dumbbell incline rear lateral raise	dumbbell incline rear lateral raise	vYk8lqw	strength	肩部
哑铃上斜划船	dumbbell incline row	7vG5o25	strength	背部
哑铃上斜肩平举	dumbbell incline shoulder raise	6e2DcYX	strength	胸部
哑铃上斜耸肩	dumbbell incline shrug	JymLInS	strength	背部
Dumbbell Incline Single-Arm Fly	Dumbbell Incline Single-Arm Fly	Gw2HFvW	strength	胸部
Dumbbell Incline Single-Arm Fly On Exercise Ball	Dumbbell Incline Single-Arm Fly On Exercise Ball	LLNh6q5	strength	胸部
Dumbbell Incline Single-Arm Hammer Press	Dumbbell Incline Single-Arm Hammer Press	LL1UiTX	strength	手臂
Dumbbell Incline Single-Arm Hammer Press On Exercise Ball	Dumbbell Incline Single-Arm Hammer Press On Exercise Ball	jDnrkar	strength	手臂
Dumbbell Incline Single-Arm Lateral Raise	Dumbbell Incline Single-Arm Lateral Raise	aTNKZiC	strength	肩部
Dumbbell Incline Single-Arm Press	Dumbbell Incline Single-Arm Press	rDAiRf9	strength	胸部
Dumbbell Incline Single-Arm Press On Exercise Ball	Dumbbell Incline Single-Arm Press On Exercise Ball	Bg5JKSH	strength	胸部
dumbbell incline t-raise	dumbbell incline t-raise	jgbvVJ0	strength	肩部
哑铃上斜肱三头肌伸展	dumbbell incline triceps extension	OVIKwsd	strength	手臂
dumbbell incline twisted flyes	dumbbell incline twisted flyes	1PLE8e9	strength	胸部
Dumbbell Incline Two-Arm Extension	Dumbbell Incline Two-Arm Extension	U7D9Fx3	strength	手臂
dumbbell incline y-raise	dumbbell incline y-raise	PbzNu7c	strength	背部
dumbbell iron cross	dumbbell iron cross	1RIkUHT	strength	肩部
哑铃后踢	dumbbell kickback	W6PxUkg	strength	手臂
dumbbell kickbacks on exercise ball	dumbbell kickbacks on exercise ball	cAvTaSg	strength	手臂
Dumbbell Kneeling Biceps Curl Exercise Ball	Dumbbell Kneeling Biceps Curl Exercise Ball	2JCuFTU	strength	手臂
dumbbell lateral to front raise	dumbbell lateral to front raise	xMjBKwn	strength	肩部
哑铃箭步蹲	dumbbell lunge	RRWFUcw	strength	腿部
哑铃箭步蹲带肱二头肌弯举	Dumbbell Lunge With Biceps Curl	Mz6lLcW	strength	手臂
哑铃俯卧交替伸展	dumbbell lying alternate extension	NfP83rA	strength	手臂
dumbbell lying elbow press	dumbbell lying elbow press	eOCOwIR	strength	手臂
dumbbell lying extension (across face)	dumbbell lying extension (across face)	L2V5Nan	strength	手臂
dumbbell lying external shoulder rotation	dumbbell lying external shoulder rotation	bmBf7LN	strength	肩部
dumbbell lying hammer press	dumbbell lying hammer press	7gdLIXa	strength	胸部
dumbbell lying on floor rear delt raise	dumbbell lying on floor rear delt raise	Ion0XWz	strength	肩部
dumbbell lying pronation	dumbbell lying pronation	mym4hJo	strength	前臂
dumbbell lying pronation on floor	dumbbell lying pronation on floor	7RWNjiB	strength	前臂
dumbbell lying pullover on exercise ball	dumbbell lying pullover on exercise ball	iK59oEA	strength	胸部
dumbbell lying rear delt row	dumbbell lying rear delt row	XUUD0Fs	strength	背部
dumbbell lying rear lateral raise	dumbbell lying rear lateral raise	53Ttlck	strength	肩部
哑铃俯卧单伸展	dumbbell lying single extension	6MfS53i	strength	手臂
Dumbbell Lying Single-Arm Deltoid Rear	Dumbbell Lying Single-Arm Deltoid Rear	gSw59a4	strength	肩部
Dumbbell Lying Single-Arm Press	Dumbbell Lying Single-Arm Press	K3dIO25	strength	胸部
Dumbbell Lying Single-Arm Pronated Triceps Extension	Dumbbell Lying Single-Arm Pronated Triceps Extension	wyaqzOS	strength	手臂
Dumbbell Lying Single-Arm Rear Lateral Raise	Dumbbell Lying Single-Arm Rear Lateral Raise	KwFGiEP	strength	肩部
Dumbbell Lying Single-Arm Supinated Triceps Extension	Dumbbell Lying Single-Arm Supinated Triceps Extension	zZlORz6	strength	手臂
dumbbell lying supination	dumbbell lying supination	M2Pm3zj	strength	前臂
dumbbell lying supination on floor	dumbbell lying supination on floor	rEhi2o5	strength	前臂
dumbbell lying supine biceps curl	dumbbell lying supine biceps curl	XVzF3iZ	strength	手臂
dumbbell lying supine curl	dumbbell lying supine curl	KUaZst7	strength	手臂
哑铃俯卧肱三头肌伸展	dumbbell lying triceps extension	mpKZGWz	strength	手臂
哑铃俯卧宽弯举	dumbbell lying wide curl	qm9veZw	strength	手臂
dumbbell neutral grip bench press	dumbbell neutral grip bench press	pP8wP2P	strength	手臂
dumbbell over bench neutral wrist curl	dumbbell over bench neutral wrist curl	BKa8dmT	strength	手臂
哑铃越卧推反腕弯举	dumbbell over bench reverse wrist curl	3tAXPQ6	strength	前臂
Dumbbell Over Bench Single-Arm Neutral Wrist Curl	Dumbbell Over Bench Single-Arm Neutral Wrist Curl	IvV6C9M	strength	手臂
Dumbbell Over Bench Single-Arm Reverse Wrist Curl	Dumbbell Over Bench Single-Arm Reverse Wrist Curl	4Jc36XM	strength	前臂
Dumbbell Over Bench Single-Arm Wrist Curl	Dumbbell Over Bench Single-Arm Wrist Curl	7AnZtSv	strength	前臂
哑铃越卧推腕弯举	dumbbell over bench wrist curl	D1xYJAU	strength	前臂
dumbbell palm rotational bent over row	dumbbell palm rotational bent over row	wt6rwjk	strength	背部
dumbbell palms in incline bench press	dumbbell palms in incline bench press	8eqjhOl	strength	手臂
dumbbell plyo squat	dumbbell plyo squat	S4pwGlc	strength	腿部
dumbbell preacher curl	dumbbell preacher curl	jivWf8n	strength	手臂
dumbbell preacher curl over exercise ball	dumbbell preacher curl over exercise ball	hwygydB	strength	手臂
dumbbell preacher hammer curl	dumbbell preacher hammer curl	F1KxjBa	strength	手臂
dumbbell press on exercise ball	dumbbell press on exercise ball	O8o7q4d	strength	胸部
dumbbell pronate-grip triceps extension	dumbbell pronate-grip triceps extension	bpJL2Qs	strength	手臂
dumbbell prone incline curl	dumbbell prone incline curl	mwpPcr1	strength	手臂
dumbbell prone incline hammer curl	dumbbell prone incline hammer curl	cWemPG8	strength	手臂
哑铃仰卧上拉	dumbbell pullover	9XjtHvS	strength	胸部
dumbbell pullover hip extension on exercise ball	dumbbell pullover hip extension on exercise ball	lI7easp	strength	胸部
dumbbell pullover on exercise ball	dumbbell pullover on exercise ball	FSD6PGL	strength	胸部
dumbbell push press	dumbbell push press	FS63wTN	strength	肩部
哑铃平举	dumbbell raise	c9MnDRp	strength	肩部
dumbbell rear delt raise	dumbbell rear delt raise	mu5Guxt	strength	肩部
dumbbell rear delt row (shoulder)	dumbbell rear delt row (shoulder)	EKXOMEh	strength	肩部
哑铃后飞鸟	dumbbell rear fly	8DiFDVA	strength	肩部
dumbbell rear lateral raise	dumbbell rear lateral raise	v1qBec9	strength	肩部
dumbbell rear lateral raise (support head)	dumbbell rear lateral raise (support head)	UzkLrem	strength	肩部
哑铃后箭步蹲	dumbbell rear lunge	SSsBDwB	strength	腿部
哑铃反卧推推举	dumbbell reverse bench press	UIbGx6H	strength	胸部
dumbbell reverse preacher curl	dumbbell reverse preacher curl	O8Aq69u	strength	手臂
dumbbell reverse spider curl	dumbbell reverse spider curl	6sMAmNv	strength	手臂
哑铃反腕弯举	dumbbell reverse wrist curl	BLCvwr2	strength	前臂
Dumbbell Reverse-Grip Biceps Curl	Dumbbell Reverse-Grip Biceps Curl	e4ojVhP	strength	手臂
Dumbbell Reverse-Grip Incline Bench Single-Arm Row	Dumbbell Reverse-Grip Incline Bench Single-Arm Row	ZIViNh1	strength	背部
Dumbbell Reverse-Grip Incline Bench Two-Arm Row	Dumbbell Reverse-Grip Incline Bench Two-Arm Row	9pQSkH8	strength	背部
Dumbbell Reverse-Grip Row	Dumbbell Reverse-Grip Row	KQfySvS	strength	背部
dumbbell romanian deadlift	dumbbell romanian deadlift	rR0LJzx	strength	腿部
dumbbell rotation reverse fly	dumbbell rotation reverse fly	prbWx1D	strength	肩部
dumbbell scott press	dumbbell scott press	5vfAI0I	strength	肩部
哑铃坐姿交替前平举	dumbbell seated alternate front raise	gH5fRsC	strength	肩部
dumbbell seated alternate hammer curl on exercise ball	dumbbell seated alternate hammer curl on exercise ball	QLRmNeT	strength	手臂
哑铃坐姿交替推举	dumbbell seated alternate press	QT5Q0nK	strength	肩部
哑铃坐姿卧推伸展	dumbbell seated bench extension	JhYSVwT	strength	手臂
dumbbell seated bent arm lateral raise	dumbbell seated bent arm lateral raise	JzQbv7J	strength	肩部
哑铃坐姿屈越交替后踢	dumbbell seated bent over alternate kickback	x0lwvfq	strength	手臂
哑铃坐姿屈越肱三头肌伸展	dumbbell seated bent over triceps extension	4ievMJ9	strength	手臂
哑铃坐姿肱二头肌弯举	Dumbbell Seated Biceps Curl	xiA6lRr	strength	手臂
dumbbell seated biceps curl (on stability ball)	dumbbell seated biceps curl (on stability ball)	WgJnBH5	strength	手臂
dumbbell seated biceps curl to shoulder press	dumbbell seated biceps curl to shoulder press	OeL23VY	strength	手臂
哑铃坐姿小腿平举	dumbbell seated calf raise	r29jP7S	strength	小腿
哑铃坐姿弯举	dumbbell seated curl	TiaZTxx	strength	手臂
哑铃坐姿前平举	dumbbell seated front raise	Ys97II0	strength	肩部
dumbbell seated hammer curl	dumbbell seated hammer curl	IGtBdNT	strength	手臂
dumbbell seated inner biceps curl	dumbbell seated inner biceps curl	KXyoEtA	strength	手臂
哑铃坐姿后踢	dumbbell seated kickback	en550rk	strength	手臂
dumbbell seated lateral raise	dumbbell seated lateral raise	hrrS0Ed	strength	肩部
dumbbell seated neutral wrist curl	dumbbell seated neutral wrist curl	uJmK7Z1	strength	手臂
dumbbell seated palms up wrist curl	dumbbell seated palms up wrist curl	2dImyQ8	strength	前臂
dumbbell seated preacher curl	dumbbell seated preacher curl	7D5bgLT	strength	手臂
Dumbbell Seated Reverse-Grip Concentration Curl	Dumbbell Seated Reverse-Grip Concentration Curl	lyKCLmK	strength	手臂
Dumbbell Seated Reverse-Grip Single-Arm Overhead Triceps Extension	Dumbbell Seated Reverse-Grip Single-Arm Overhead Triceps Extension	5fKX7wi	strength	手臂
dumbbell seated shoulder press (parallel grip)	dumbbell seated shoulder press (parallel grip)	f1jf47L	strength	肩部
Dumbbell Seated Single-Arm Biceps Curl On Exercise Ball With Leg Raised	Dumbbell Seated Single-Arm Biceps Curl On Exercise Ball With Leg Raised	84sESNy	strength	手臂
Dumbbell Seated Single-Arm Kickback	Dumbbell Seated Single-Arm Kickback	VQ3sNCn	strength	手臂
Dumbbell Seated Single-Arm Rotate	Dumbbell Seated Single-Arm Rotate	7f2jsqP	strength	前臂
Dumbbell Seated Single-Leg Calf Raise	Dumbbell Seated Single-Leg Calf Raise	Ia7tumC	strength	小腿
Dumbbell Seated Single-Leg Calf Raise - Hammer Grip	Dumbbell Seated Single-Leg Calf Raise - Hammer Grip	FxhcxUW	strength	小腿
Dumbbell Seated Single-Leg Calf Raise - Palm Up	Dumbbell Seated Single-Leg Calf Raise - Palm Up	VW88JNd	strength	小腿
哑铃坐姿肱三头肌伸展	dumbbell seated triceps extension	kont8Ut	strength	手臂
哑铃耸肩	dumbbell shrug	NJzBsGJ	strength	背部
dumbbell side bend	dumbbell side bend	IpONWYv	strength	核心
哑铃侧平板支撑带后飞鸟	dumbbell side plank with rear fly	X6ytgYZ	strength	背部
Dumbbell Side-Lying One Hand Raise	Dumbbell Side-Lying One Hand Raise	fTlkJop	strength	肩部
dumbbell single arm overhead carry	dumbbell single arm overhead carry	mWBtgmb	strength	肩部
哑铃单腿小腿平举	dumbbell single leg calf raise	1kB3Wmk	strength	小腿
哑铃单腿硬拉	dumbbell single leg deadlift	gKozT8X	strength	腿部
dumbbell single leg deadlift with stepbox support	dumbbell single leg deadlift with stepbox support	daBmy1Y	strength	腿部
dumbbell single leg split squat	dumbbell single leg split squat	qx4fgX7	strength	腿部
哑铃单腿深蹲	dumbbell single leg squat	H6ybluc	strength	腿部
Dumbbell Single-Arm Bench Fly	Dumbbell Single-Arm Bench Fly	o5Jsk92	strength	胸部
Dumbbell Single-Arm Bent-Over Row	Dumbbell Single-Arm Bent-Over Row	C0MA9bC	strength	背部
Dumbbell Single-Arm Chest Fly On Exercise Ball	Dumbbell Single-Arm Chest Fly On Exercise Ball	Bpkf41o	strength	胸部
Dumbbell Single-Arm Concentration Curl (On Stability Ball)	Dumbbell Single-Arm Concentration Curl (On Stability Ball)	k5IpyHg	strength	手臂
Dumbbell Single-Arm Decline Chest Press	Dumbbell Single-Arm Decline Chest Press	REGM1dE	strength	胸部
Dumbbell Single-Arm Fly On Exercise Ball	Dumbbell Single-Arm Fly On Exercise Ball	Am02iPd	strength	胸部
Dumbbell Single-Arm French Press On Exercise Ball	Dumbbell Single-Arm French Press On Exercise Ball	W7yh3Yo	strength	手臂
Dumbbell Single-Arm Hammer Preacher Curl	Dumbbell Single-Arm Hammer Preacher Curl	4dF3maG	strength	手臂
Dumbbell Single-Arm Hammer Press On Exercise Ball	Dumbbell Single-Arm Hammer Press On Exercise Ball	VYmYxK5	strength	手臂
Dumbbell Single-Arm Incline Chest Press	Dumbbell Single-Arm Incline Chest Press	PDaMuyV	strength	胸部
Dumbbell Single-Arm Kickback	Dumbbell Single-Arm Kickback	bQy2Eni	strength	手臂
Dumbbell Single-Arm Lateral Raise	Dumbbell Single-Arm Lateral Raise	n5cWCsI	strength	肩部
Dumbbell Single-Arm Lateral Raise With Support	Dumbbell Single-Arm Lateral Raise With Support	Yg7MJAT	strength	肩部
Dumbbell Single-Arm Press On Exercise Ball	Dumbbell Single-Arm Press On Exercise Ball	QZFv5ui	strength	胸部
Dumbbell Single-Arm Prone Curl	Dumbbell Single-Arm Prone Curl	JWjujiY	strength	手臂
Dumbbell Single-Arm Prone Hammer Curl	Dumbbell Single-Arm Prone Hammer Curl	LIGZSTA	strength	手臂
Dumbbell Single-Arm Pullover On Exercise Ball	Dumbbell Single-Arm Pullover On Exercise Ball	bQHPBU3	strength	胸部
Dumbbell Single-Arm Reverse Fly (With Support)	Dumbbell Single-Arm Reverse Fly (With Support)	e25F58f	strength	肩部
Dumbbell Single-Arm Reverse Preacher Curl	Dumbbell Single-Arm Reverse Preacher Curl	bWxq4op	strength	手臂
Dumbbell Single-Arm Reverse Spider Curl	Dumbbell Single-Arm Reverse Spider Curl	VdLZ3nB	strength	手臂
Dumbbell Single-Arm Reverse Wrist Curl	Dumbbell Single-Arm Reverse Wrist Curl	BwSNDGt	strength	前臂
Dumbbell Single-Arm Reverse-Grip Press	Dumbbell Single-Arm Reverse-Grip Press	Ze7MoIb	strength	胸部
Dumbbell Single-Arm Seated Biceps Curl On Exercise Ball	Dumbbell Single-Arm Seated Biceps Curl On Exercise Ball	s999Hdo	strength	手臂
Dumbbell Single-Arm Seated Hammer Curl	Dumbbell Single-Arm Seated Hammer Curl	jK2hZ6n	strength	手臂
Dumbbell Single-Arm Seated Neutral Wrist Curl	Dumbbell Single-Arm Seated Neutral Wrist Curl	YtaCTYl	strength	前臂
Dumbbell Single-Arm Shoulder Press	Dumbbell Single-Arm Shoulder Press	1TkiAFK	strength	肩部
Dumbbell Single-Arm Snatch	Dumbbell Single-Arm Snatch	6pTkI99	strength	腿部
Dumbbell Single-Arm Standing Curl	Dumbbell Single-Arm Standing Curl	ffQsyBj	strength	手臂
Dumbbell Single-Arm Standing Hammer Curl	Dumbbell Single-Arm Standing Hammer Curl	2sQGZ5b	strength	手臂
Dumbbell Single-Arm Triceps Extension (On Bench)	Dumbbell Single-Arm Triceps Extension (On Bench)	nAuHPcD	strength	手臂
Dumbbell Single-Arm Upright Row	Dumbbell Single-Arm Upright Row	6cKQC5E	strength	肩部
Dumbbell Single-Arm Wrist Curl	Dumbbell Single-Arm Wrist Curl	q8aHNoF	strength	前臂
Dumbbell Single-Arm Zottman Preacher Curl	Dumbbell Single-Arm Zottman Preacher Curl	sxY5Biu	strength	手臂
Dumbbell Single-Leg Fly On Exercise Ball	Dumbbell Single-Leg Fly On Exercise Ball	pH2x2jj	strength	胸部
哑铃深蹲	dumbbell squat	HsvHqgf	strength	腿部
dumbbell standing alternate hammer curl and press	dumbbell standing alternate hammer curl and press	LeaZOIz	strength	手臂
dumbbell standing alternate overhead press	dumbbell standing alternate overhead press	bBi35y3	strength	肩部
哑铃站姿交替平举	dumbbell standing alternate raise	SxHteRW	strength	肩部
Dumbbell Standing Alternating Triceps Kickback	Dumbbell Standing Alternating Triceps Kickback	Gi2BXfK	strength	手臂
dumbbell standing around world	dumbbell standing around world	RSOsp5d	strength	肩部
Dumbbell Standing Bent Over Single-Arm Triceps Extension	Dumbbell Standing Bent Over Single-Arm Triceps Extension	CJwa0vD	strength	手臂
Dumbbell Standing Bent Over Two-Arm Triceps Extension	Dumbbell Standing Bent Over Two-Arm Triceps Extension	3T12T87	strength	手臂
哑铃站姿肱二头肌弯举	dumbbell standing biceps curl	3s4NnTh	strength	手臂
哑铃站姿小腿平举	dumbbell standing calf raise	dPmaUaU	strength	小腿
dumbbell standing concentration curl	dumbbell standing concentration curl	7inpWch	strength	手臂
dumbbell standing front raise above head	dumbbell standing front raise above head	laVRfDf	strength	肩部
dumbbell standing inner biceps curl	dumbbell standing inner biceps curl	vKilzz3	strength	手臂
哑铃站姿后踢	dumbbell standing kickback	UmpPAAe	strength	手臂
Dumbbell Standing Neutral-Grip Press	Dumbbell Standing Neutral-Grip Press	UilDHSs	strength	肩部
dumbbell standing overhead press	dumbbell standing overhead press	A6wtbuL	strength	肩部
dumbbell standing preacher curl	dumbbell standing preacher curl	hq2hyDH	strength	手臂
哑铃站姿反弯举	dumbbell standing reverse curl	0IgNjSM	strength	手臂
Dumbbell Standing Single-Arm Concentration Curl	Dumbbell Standing Single-Arm Concentration Curl	8fgqP5a	strength	手臂
Dumbbell Standing Single-Arm Curl (Over Incline Bench)	Dumbbell Standing Single-Arm Curl (Over Incline Bench)	BIb1tGo	strength	手臂
Dumbbell Standing Single-Arm Curl Over Incline Bench	Dumbbell Standing Single-Arm Curl Over Incline Bench	EmlJR2y	strength	手臂
Dumbbell Standing Single-Arm Extension	Dumbbell Standing Single-Arm Extension	BCUR88E	strength	手臂
Dumbbell Standing Single-Arm Palm In Press	Dumbbell Standing Single-Arm Palm In Press	ocYc6Db	strength	肩部
Dumbbell Standing Single-Arm Reverse Curl	Dumbbell Standing Single-Arm Reverse Curl	DU5Kkj2	strength	手臂
哑铃站姿肱三头肌伸展	dumbbell standing triceps extension	PdmaD0N	strength	手臂
dumbbell standing zottman preacher curl	dumbbell standing zottman preacher curl	P2nRiUa	strength	手臂
Dumbbell Step Up Single Leg Balance With Biceps Curl	Dumbbell Step Up Single Leg Balance With Biceps Curl	76vfTdU	strength	手臂
dumbbell step-up	dumbbell step-up	aXtJhlg	strength	腿部
dumbbell step-up lunge	dumbbell step-up lunge	7858za8	strength	腿部
dumbbell step-up split squat	dumbbell step-up split squat	QjE2DcA	strength	腿部
dumbbell stiff leg deadlift	dumbbell stiff leg deadlift	2Ty4idJ	strength	腿部
dumbbell straight arm pullover	dumbbell straight arm pullover	i8BdLTK	strength	胸部
Dumbbell Straight-Leg Deadlift	Dumbbell Straight-Leg Deadlift	oom75KC	strength	腿部
dumbbell sumo pull through	dumbbell sumo pull through	BmrwWzo	strength	腿部
dumbbell supported squat	dumbbell supported squat	r5DgrW9	strength	腿部
dumbbell tate press	dumbbell tate press	s5PdDyY	strength	手臂
Dumbbell Triceps Kickback With Stork Stance	Dumbbell Triceps Kickback With Stork Stance	wOLmCXc	strength	手臂
dumbbell twisting bench press	dumbbell twisting bench press	z6TAHoT	strength	手臂
dumbbell upright row	dumbbell upright row	ainizkb	strength	肩部
dumbbell upright row (back pov)	dumbbell upright row (back pov)	Iptlv6x	strength	肩部
dumbbell upright shoulder external rotation	dumbbell upright shoulder external rotation	u1iHcoD	strength	肩部
dumbbell w-press	dumbbell w-press	vmwLyCg	strength	肩部
dumbbell waiter biceps curl	dumbbell waiter biceps curl	KOpzGBL	strength	手臂
dumbbell zottman curl	dumbbell zottman curl	kXaIn5A	strength	手臂
dumbbell zottman preacher curl	dumbbell zottman preacher curl	y5U5B9Y	strength	手臂
dumbbells seated triceps extension	dumbbells seated triceps extension	FQXdXzY	strength	手臂
Dynamic Chest Stretch	Dynamic Chest Stretch	3uj0Ozg	stretch	胸部
elbow dips	elbow dips	LkoAWAE	strength	手臂
elbow lift - reverse push-up	elbow lift - reverse push-up	wbUYILZ	strength	背部
elbow-to-knee	elbow-to-knee	jvp6DiD	strength	核心
elevator	elevator	zYmNaoY	strength	背部
exercise ball alternating arm ups	exercise ball alternating arm ups	b5uBMv2	strength	背部
exercise ball back extension with arms extended	exercise ball back extension with arms extended	PERjVm8	strength	背部
exercise ball back extension with hands behind head	exercise ball back extension with hands behind head	o1HGDSq	strength	背部
exercise ball back extension with knees off ground	exercise ball back extension with knees off ground	WME869U	strength	背部
exercise ball back extension with rotation	exercise ball back extension with rotation	WVD66ff	strength	背部
exercise ball dip	exercise ball dip	kprile3	strength	手臂
exercise ball hip flexor stretch	exercise ball hip flexor stretch	2LQkNPW	stretch	腿部
exercise ball hug	exercise ball hug	d7z1Y7V	strength	背部
exercise ball lat stretch	exercise ball lat stretch	sM84pE4	stretch	背部
exercise ball lower back stretch (pyramid)	exercise ball lower back stretch (pyramid)	yU7w7CA	stretch	背部
exercise ball lying side lat stretch	exercise ball lying side lat stretch	rTbyBYV	stretch	背部
exercise ball on the wall calf raise	exercise ball on the wall calf raise	xo6sENf	strength	小腿
exercise ball on the wall calf raise (tennis ball between ankles)	exercise ball on the wall calf raise (tennis ball between ankles)	FY3UdNT	strength	小腿
exercise ball on the wall calf raise (tennis ball between knees)	exercise ball on the wall calf raise (tennis ball between knees)	j74M6Zn	strength	小腿
exercise ball pike push up	exercise ball pike push up	sVvXT5J	strength	胸部
Exercise Ball Prsingle-Leg Raise	Exercise Ball Prsingle-Leg Raise	lCKm4Rs	strength	背部
exercise ball seated hamstring stretch	exercise ball seated hamstring stretch	yRYyfdA	stretch	腿部
exercise ball seated triceps stretch	exercise ball seated triceps stretch	7ePTw4B	stretch	手臂
Exercise Ball Single-Leg Prone Lower Body Rotation	Exercise Ball Single-Leg Prone Lower Body Rotation	kKYTkjJ	strength	腿部
Exercise Ball Single-Legged Diagonal Kick Hamstring Curl	Exercise Ball Single-Legged Diagonal Kick Hamstring Curl	GOJKFfO	strength	腿部
exercise ball supine triceps extension	exercise ball supine triceps extension	Gm2Uv1z	strength	手臂
EZ-Bar Anti Gravity Press	EZ-Bar Anti Gravity Press	fprd84i	strength	肩部
ez-bar biceps curl (with arm blaster)	ez-bar biceps curl (with arm blaster)	tJ5nYqo	strength	手臂
ez-bar close-grip bench press	ez-bar close-grip bench press	da4cXST	strength	手臂
EZ-Bar Close-Grip Curl	EZ-Bar Close-Grip Curl	V4ryaZa	strength	手臂
EZ-Bar Close-Grip Preacher Curl	EZ-Bar Close-Grip Preacher Curl	hacCyUv	strength	手臂
EZ-Bar Curl	EZ-Bar Curl	6TG6x2w	strength	手臂
EZ-Bar Decline Close-Grip Face Press	EZ-Bar Decline Close-Grip Face Press	DgZQ11d	strength	手臂
EZ-Bar Decline Triceps Extension	EZ-Bar Decline Triceps Extension	CQHoDm0	strength	手臂
EZ-Bar French Press On Exercise Ball	EZ-Bar French Press On Exercise Ball	CFN9P8G	strength	手臂
EZ-Bar Incline Triceps Extension	EZ-Bar Incline Triceps Extension	KyLtiLT	strength	手臂
EZ-Bar Jm Bench Press	EZ-Bar Jm Bench Press	hnOYgH3	strength	手臂
EZ-Bar Lying Bent Arms Pullover	EZ-Bar Lying Bent Arms Pullover	nDK1HJ0	strength	背部
EZ-Bar Lying Close-Grip Triceps Extension Behind Head	EZ-Bar Lying Close-Grip Triceps Extension Behind Head	6CKUx7o	strength	手臂
EZ-Bar Reverse-Grip Bent Over Row	EZ-Bar Reverse-Grip Bent Over Row	G8dXpNG	strength	背部
EZ-Bar Reverse-Grip Curl	EZ-Bar Reverse-Grip Curl	Y5X65IB	strength	手臂
EZ-Bar Reverse-Grip Preacher Curl	EZ-Bar Reverse-Grip Preacher Curl	vBNyir7	strength	手臂
EZ-Bar Seated Close-Grip Concentration Curl	EZ-Bar Seated Close-Grip Concentration Curl	Dsfz0Id	strength	手臂
EZ-Bar Seated Curls	EZ-Bar Seated Curls	jtFKbt5	strength	手臂
EZ-Bar Seated Triceps Extension	EZ-Bar Seated Triceps Extension	iaapw0g	strength	手臂
EZ-Bar Spider Curl	EZ-Bar Spider Curl	2kattbR	strength	手臂
EZ-Bar Standing French Press	EZ-Bar Standing French Press	1cTf2Ux	strength	手臂
EZ-Barbell Standing Wide-Grip Biceps Curl	EZ-Barbell Standing Wide-Grip Biceps Curl	OVTZ65k	strength	手臂
finger curls	finger curls	awG04cF	strength	前臂
flag	flag	pQ0Mx1Z	strength	核心
flexion leg sit up (bent knee)	flexion leg sit up (bent knee)	AR0ig3o	strength	核心
flexion leg sit up (straight arm)	flexion leg sit up (straight arm)	KZn52RC	strength	核心
floor fly (with barbell)	floor fly (with barbell)	neonEDL	strength	胸部
flutter kicks	flutter kicks	UVo2Qs2	strength	腿部
forward jump	forward jump	uZKq7lo	strength	腿部
Forward Lunge	Forward Lunge	iqH55N8	strength	腿部
frankenstein squat	frankenstein squat	bdWcbaU	strength	腿部
frog crunch	frog crunch	FFRP97T	strength	核心
frog planche	frog planche	rQhGcin	strength	核心
front lever	front lever	PkCN2lv	strength	核心
front lever reps	front lever reps	hbY9wqG	strength	背部
full maltese	full maltese	YRaCa5Y	strength	核心
full planche	full planche	YZ4961r	strength	核心
full planche push-up	full planche push-up	gw9PqGk	strength	胸部
Gironda Sternum Chin-Up	Gironda Sternum Chin-Up	IL0JUxR	strength	背部
glute bridge march	glute bridge march	GibBPPg	strength	腿部
Glute Bridge Two-Leg On Bench	Glute Bridge Two-Leg On Bench	aWedzZX	strength	腿部
glute-ham raise	glute-ham raise	Vvwjz6N	strength	腿部
gorilla chin	gorilla chin	bmwlYvD	strength	核心
groin crunch	groin crunch	mWppALS	strength	核心
hack calf raise	hack calf raise	2ORFMoR	strength	小腿
Hack Single-Leg Calf Raise	Hack Single-Leg Calf Raise	AxFoqAD	strength	小腿
Half Knee Bends	Half Knee Bends	ia6kIIl	cardio	全身
Half Sit-Up	Half Sit-Up	iQ241UP	strength	核心
腘绳肌拉伸	hamstring stretch	99rWm7w	stretch	腿部
hands bike	hands bike	pAIWRGu	strength	胸部
Hands Clasped Circular Toe Touch	Hands Clasped Circular Toe Touch	B5xca8s	strength	腿部
Hands Reversed Clasped Circular Toe Touch	Hands Reversed Clasped Circular Toe Touch	yq3GAJX	strength	腿部
handstand	handstand	XooAdhl	strength	手臂
handstand push-up	handstand push-up	rQxwMxO	strength	手臂
hanging leg hip raise	hanging leg hip raise	VEcJRo2	strength	核心
hanging oblique knee raise	hanging oblique knee raise	BaE7O6U	strength	核心
hanging pike	hanging pike	gdPIyyO	strength	核心
hanging straight twisting leg hip raise	hanging straight twisting leg hip raise	Q6bvyen	strength	核心
Hanging Straight-Leg Hip Raise	Hanging Straight-Leg Hip Raise	pj0X0tF	strength	核心
Hanging Straight-Leg Raise	Hanging Straight-Leg Raise	4Ml7QFO	strength	核心
high knee against wall	high knee against wall	ealLwvX	cardio	全身
髋平举屈膝	hip raise (bent knee)	196HJGw	strength	核心
hug knees to chest	hug knees to chest	znP9SIh	strength	腿部
hyght dumbbell fly	hyght dumbbell fly	P9ZRyLT	strength	胸部
hyperextension	hyperextension	zhMwOwE	strength	背部
hyperextension (on bench)	hyperextension (on bench)	zkgRrbK	strength	背部
impossible dips	impossible dips	05Cf2v8	strength	手臂
inchworm	inchworm	TV87DNB	strength	核心
incline close-grip push-up	incline close-grip push-up	1YB40kg	strength	手臂
incline leg hip raise (leg straight)	incline leg hip raise (leg straight)	eVxAzgz	strength	核心
incline push up depth jump	incline push up depth jump	CB8WET1	strength	胸部
incline push-up	incline push-up	B1EVP9F	strength	胸部
incline push-up (on box)	incline push-up (on box)	F7vjXqT	strength	胸部
Incline Reverse-Grip Push-Up	Incline Reverse-Grip Push-Up	XaaRnRn	strength	胸部
incline scapula push up	incline scapula push up	GdMa1ET	strength	胸部
incline twisting sit-up	incline twisting sit-up	9ZGZuOD	strength	核心
intermediate hip flexor and quad stretch	intermediate hip flexor and quad stretch	tFGKm99	stretch	腿部
inverse leg curl (bench support)	inverse leg curl (bench support)	ms7tjSG	strength	腿部
inverse leg curl (on pull-up cable machine)	inverse leg curl (on pull-up cable machine)	0rHfvy9	strength	腿部
inverted row	inverted row	1YUWDNZ	strength	背部
inverted row bent knees	inverted row bent knees	VPPtusI	strength	背部
inverted row on bench	inverted row on bench	Mxa7Cr8	strength	背部
inverted row with straps	inverted row with straps	jdiExfW	strength	背部
iron cross stretch	iron cross stretch	p5v6rdT	stretch	腿部
isometric chest squeeze	isometric chest squeeze	HbSG1Pw	strength	胸部
isometric wipers	isometric wipers	11wrviz	strength	胸部
jack burpee	jack burpee	mr7pkqP	cardio	全身
Jack Jump	Jack Jump	1g5bPpA	cardio	全身
jackknife sit-up	jackknife sit-up	mbkgB44	strength	核心
janda sit-up	janda sit-up	1GPHRyK	strength	核心
跳深蹲	jump squat	LIlE5Tn	strength	腿部
kettlebell advanced windmill	kettlebell advanced windmill	Kal9cQQ	strength	核心
kettlebell alternating hang clean	kettlebell alternating hang clean	I4tibZG	strength	前臂
kettlebell alternating press	kettlebell alternating press	5KLbZWx	strength	肩部
kettlebell alternating press on floor	kettlebell alternating press on floor	7w6i0vE	strength	胸部
kettlebell alternating renegade row	kettlebell alternating renegade row	b9kqlBy	strength	背部
kettlebell alternating row	kettlebell alternating row	Ca76jUE	strength	背部
kettlebell arnold press	kettlebell arnold press	Mr8d4KA	strength	肩部
壶铃屈推举	kettlebell bent press	kjE55n5	strength	核心
kettlebell bottoms up clean from the hang position	kettlebell bottoms up clean from the hang position	4KJEpzb	strength	手臂
kettlebell double alternating hang clean	kettlebell double alternating hang clean	a4F9Oyc	strength	手臂
kettlebell double jerk	kettlebell double jerk	tznL2Ad	strength	肩部
kettlebell double push press	kettlebell double push press	I4KkPdl	strength	肩部
kettlebell double snatch	kettlebell double snatch	M74kdvm	strength	肩部
kettlebell double windmill	kettlebell double windmill	OaE7CpD	strength	核心
Kettlebell Extended Range Single-Arm Press On Floor	Kettlebell Extended Range Single-Arm Press On Floor	j6uIfep	strength	胸部
kettlebell figure 8	kettlebell figure 8	L4ay0PW	strength	核心
壶铃前深蹲	kettlebell front squat	DB0n8AG	strength	腿部
kettlebell goblet squat	kettlebell goblet squat	ZA8b5hc	strength	腿部
kettlebell hang clean	kettlebell hang clean	LHWF7us	strength	腿部
kettlebell lunge pass through	kettlebell lunge pass through	WKMQzCD	strength	腿部
kettlebell pistol squat	kettlebell pistol squat	5bpPTHv	strength	腿部
kettlebell plyo push-up	kettlebell plyo push-up	ktf3nvW	strength	胸部
壶铃坐姿推举	kettlebell seated press	89HVjEp	strength	肩部
Kettlebell Seated Two-Arm Military Press	Kettlebell Seated Two-Arm Military Press	ZEkjZDi	strength	肩部
kettlebell seesaw press	kettlebell seesaw press	UDm6cGl	strength	肩部
Kettlebell Single-Arm Clean And Jerk	Kettlebell Single-Arm Clean And Jerk	vzAxBtt	strength	肩部
Kettlebell Single-Arm Floor Press	Kettlebell Single-Arm Floor Press	rg59QCH	strength	胸部
Kettlebell Single-Arm Jerk	Kettlebell Single-Arm Jerk	S37C94C	strength	肩部
Kettlebell Single-Arm Military Press To The Side	Kettlebell Single-Arm Military Press To The Side	yCvYdi7	strength	肩部
Kettlebell Single-Arm Push Press	Kettlebell Single-Arm Push Press	osdXT3K	strength	肩部
Kettlebell Single-Arm Row	Kettlebell Single-Arm Row	g9AsZ8P	strength	背部
Kettlebell Single-Arm Snatch	Kettlebell Single-Arm Snatch	aXcUyKb	strength	肩部
kettlebell sumo high pull	kettlebell sumo high pull	8ARQ9Hw	strength	背部
kettlebell swing	kettlebell swing	UHJlbu3	strength	腿部
kettlebell thruster	kettlebell thruster	yWxMvB5	strength	肩部
Kettlebell Turkish Get-Up (Squat Style)	Kettlebell Turkish Get-Up (Squat Style)	Ha7SZ3y	strength	腿部
Kettlebell Two-Arm Clean	Kettlebell Two-Arm Clean	7Ba7bQ2	strength	肩部
Kettlebell Two-Arm Military Press	Kettlebell Two-Arm Military Press	blBXysN	strength	肩部
Kettlebell Two-Arm Row	Kettlebell Two-Arm Row	u3UuCZu	strength	背部
kettlebell windmill	kettlebell windmill	9Tkqa9O	strength	核心
kick out sit	kick out sit	v7p5bYl	strength	腿部
kipping muscle up	kipping muscle up	pM07UxU	strength	背部
knee touch crunch	knee touch crunch	dTg95eZ	strength	核心
跪姿跳深蹲	kneeling jump squat	UgDm3oy	strength	腿部
kneeling lat stretch	kneeling lat stretch	f38OEuO	stretch	背部
Kneeling Plank Tap Shoulder	Kneeling Plank Tap Shoulder	h1ezqSu	strength	核心
Kneeling Push-Up	Kneeling Push-Up	ZOuKWir	strength	胸部
korean dips	korean dips	rWoBmi5	strength	胸部
l-pull-up	l-pull-up	d1GgzTU	strength	背部
l-sit on floor	l-sit on floor	UpWmA5E	strength	核心
landmine 180	landmine 180	QYysSLV	strength	核心
landmine lateral raise	landmine lateral raise	eXMFHww	strength	肩部
lean planche	lean planche	LYJodFS	strength	核心
left hook (boxing)	left hook (boxing)	hoXt6wv	strength	肩部
leg pull in flat bench	leg pull in flat bench	OyoZ3Pu	strength	核心
腿上腘绳肌拉伸	leg up hamstring stretch	sU5BrfP	stretch	腿部
london bridge	london bridge	bLyQokI	strength	背部
lower back curl	lower back curl	ANbbry2	strength	背部
箭步蹲带跳	lunge with jump	PM1PZjg	strength	腿部
箭步蹲带转体	lunge with twist	K9VL0Jq	strength	核心
俯卧哑铃腿弯举	Lying Dumbbell Leg Curl	FkBIE6a	strength	腿部
lying elbow to knee	lying elbow to knee	AQIhRjM	strength	核心
lying leg raise flat bench	lying leg raise flat bench	WhuFnR7	strength	核心
lying leg-hip raise	lying leg-hip raise	9IxJdtC	strength	核心
Lying Windshield Wipers	Lying Windshield Wipers	UGhRD1A	strength	核心
器械交替腿推举	Machine Alternate Leg Press	V07qpXy	strength	腿部
Machine Alternating Narrow Grip Seated Row	Machine Alternating Narrow Grip Seated Row	w2oRpuH	strength	背部
Machine Assisted Pull-Up	Machine Assisted Pull-Up	MaMuGH6	strength	背部
器械屈越划船	Machine Bent Over Row	X3cqyXz	strength	背部
Machine Bent-Over Row With V-Bar	Machine Bent-Over Row With V-Bar	KWyEjtI	strength	背部
器械肱二头肌弯举	Machine Biceps Curl	q6y3OhV	strength	手臂
器械小腿推举	Machine Calf Press	7B4F5nZ	strength	小腿
器械胸推举	Machine Chest Press	DOoWcnA	strength	胸部
器械硬拉	Machine Deadlift	GUT8I22	strength	腿部
器械下斜胸推举	Machine Decline Chest Press	vsVoPHt	strength	胸部
Machine Donkey Calf Raise	Machine Donkey Calf Raise	C9LuR4A	strength	小腿
Machine Gripless Shrug	Machine Gripless Shrug	cbuFJrn	strength	背部
Machine Gripper Hands	Machine Gripper Hands	mKwcrHn	strength	前臂
Machine Hammer Grip Preacher Curl	Machine Hammer Grip Preacher Curl	OAguZoG	strength	手臂
器械高划船	Machine High Row	nZZZy9m	strength	背部
器械髋伸展	Machine Hip Extension	OPqShYN	strength	腿部
Machine Horizontal Single-Leg Press	Machine Horizontal Single-Leg Press	9KU9TYF	strength	腿部
器械上斜胸推举	Machine Incline Chest Press	jHAnWmT	strength	胸部
machine inner chest press	machine inner chest press	wDN97Ca	strength	胸部
器械跪姿腿弯举	Machine Kneeling Leg Curl	nnmCTLN	strength	腿部
器械跪姿转体	Machine Kneeling Twist	sZOR9EV	strength	核心
Machine Lateral Raise	Machine Lateral Raise	dRTfGZT	strength	肩部
Machine Lying Two-Single-Leg Curl	Machine Lying Two-Single-Leg Curl	UXpKJoq	strength	腿部
Machine Military Press	Machine Military Press	CggQhII	strength	肩部
Machine Narrow Grip Seated Row	Machine Narrow Grip Seated Row	1u36hhy	strength	背部
Machine Overhand Triceps Dip	Machine Overhand Triceps Dip	D5yqP2p	strength	手臂
Machine Preacher Curl	Machine Preacher Curl	b6hQYMb	strength	手臂
器械仰卧上拉	Machine Pullover	4U7iLb5	strength	背部
Machine Reverse Hyperextension	Machine Reverse Hyperextension	Krmb3cB	strength	腿部
Machine Reverse T-Bar Row	Machine Reverse T-Bar Row	BgljGjd	strength	背部
Machine Reverse-Grip Lateral Pulldown	Machine Reverse-Grip Lateral Pulldown	ky8FLU8	strength	背部
Machine Reverse-Grip Preacher Curl	Machine Reverse-Grip Preacher Curl	7y9JIMj	strength	手臂
Machine Reverse-Grip Vertical Row	Machine Reverse-Grip Vertical Row	ZqNOWQ6	strength	背部
Machine Rotary Calf	Machine Rotary Calf	MrgP9L6	strength	小腿
器械坐姿小腿推举	Machine Seated Calf Press	Ie9UGty	strength	小腿
器械坐姿小腿平举	Machine Seated Calf Raise	bOOdeyc	strength	小腿
器械坐姿卷腹	Machine Seated Crunch	eXFXCY0	strength	核心
Machine Seated Crunch (Chest Pad)	Machine Seated Crunch (Chest Pad)	ZnJHhMk	strength	核心
器械坐姿双杠臂屈伸	Machine Seated Dip	BRImeP8	strength	手臂
器械坐姿飞鸟	Machine Seated Fly	v3xmPAR	strength	胸部
Machine Seated Good Morning	Machine Seated Good Morning	XsCcxCC	strength	腿部
Machine Seated Hip Abduction	Machine Seated Hip Abduction	CHpahtl	strength	腿部
Machine Seated Hip Adduction	Machine Seated Hip Adduction	oHsrypV	strength	腿部
器械坐姿腿弯举	Machine Seated Leg Curl	Zg3XY7P	strength	腿部
器械坐姿腿平举卷腹	Machine Seated Leg Raise Crunch	PQ2AtC3	strength	核心
器械坐姿反飞鸟	Machine Seated Reverse Fly	myfUsKf	strength	肩部
Machine Seated Reverse Fly (Parallel Grip)	Machine Seated Reverse Fly (Parallel Grip)	xiHiJcA	strength	肩部
器械坐姿划船	Machine Seated Row	7I6LNUG	strength	背部
Machine Seated Squat Calf Raise On Leg Press Machine	Machine Seated Squat Calf Raise On Leg Press Machine	IeDEXTe	strength	小腿
器械肩推举	Machine Shoulder Press	67n3r98	strength	肩部
器械耸肩	Machine Shrug	ZZKbeMw	strength	背部
Machine Single-Arm Bent Over Row	Machine Single-Arm Bent Over Row	Fhdtwf3	strength	背部
Machine Single-Arm Lateral High Row	Machine Single-Arm Lateral High Row	OIFMAp1	strength	背部
Machine Single-Arm Lateral Wide Pulldown	Machine Single-Arm Lateral Wide Pulldown	tTuZSDT	strength	背部
Machine Single-Arm Shoulder Press	Machine Single-Arm Shoulder Press	2KGnL6M	strength	肩部
器械站姿小腿平举	Machine Standing Calf Raise	ykUOVze	strength	小腿
器械站姿胸推举	Machine Standing Chest Press	numr601	strength	胸部
Machine T Bar Row	Machine T Bar Row	aaXr7ld	strength	背部
Machine T-Bar Reverse-Grip Row	Machine T-Bar Reverse-Grip Row	FVM1AUZ	strength	背部
器械肱三头肌伸展	Machine Triceps Extension	Ser9eQp	strength	手臂
Machine Unilateral Row	Machine Unilateral Row	oROuvrX	strength	背部
march sit (wall)	march sit (wall)	sVQCCeG	strength	腿部
medicine ball catch and overhead throw	medicine ball catch and overhead throw	PsVS1QP	strength	背部
medicine ball chest pass	medicine ball chest pass	aDoFKrE	strength	胸部
medicine ball chest push from 3 point stance	medicine ball chest push from 3 point stance	dCJnuVq	strength	胸部
medicine ball chest push multiple response	medicine ball chest push multiple response	7aolH9D	strength	胸部
medicine ball chest push single response	medicine ball chest push single response	jeHtrlO	strength	胸部
medicine ball chest push with run release	medicine ball chest push with run release	pX9Elbe	strength	胸部
Medicine Ball Close-Grip Push Up	Medicine Ball Close-Grip Push Up	8K7m2SS	strength	手臂
medicine ball overhead slam	medicine ball overhead slam	oHg8eop	strength	背部
medicine ball supine chest throw	medicine ball supine chest throw	Al3tP0D	strength	手臂
mixed grip chin-up	mixed grip chin-up	T8UpLkb	strength	背部
Modified Hindu Push-Up	Modified Hindu Push-Up	epOSYUZ	strength	胸部
modified push up to lower arms	modified push up to lower arms	arvaszz	strength	前臂
monster walk	monster walk	O95afRA	strength	腿部
mountain climber	mountain climber	RJgzwny	cardio	全身
muscle up	muscle up	yJUHKTn	strength	背部
muscle-up (on vertical bar)	muscle-up (on vertical bar)	Af0EW2I	strength	背部
narrow push-up on exercise ball	narrow push-up on exercise ball	4cWjYEN	strength	手臂
颈侧拉伸	neck side stretch	x2chWLO	stretch	颈部
negative crunch	negative crunch	szIn2UK	strength	核心
腹斜肌卷腹	oblique crunch	cJgSTmh	strength	核心
oblique crunches floor	oblique crunches floor	QUDd8WS	strength	核心
olympic barbell hammer curl	olympic barbell hammer curl	o1ntciW	strength	手臂
olympic barbell triceps extension	olympic barbell triceps extension	wu5LXwz	strength	手臂
otis up	otis up	UVL20oz	strength	核心
outside leg kick push-up	outside leg kick push-up	jNU1gFQ	strength	腿部
overhead triceps stretch	overhead triceps stretch	Z5YStHW	stretch	手臂
pelvic tilt	pelvic tilt	NKJ8o6x	strength	核心
pelvic tilt into bridge	pelvic tilt into bridge	D9qe7CM	strength	腿部
peroneals stretch	peroneals stretch	XhfS1DZ	stretch	小腿
pike-to-cobra push-up	pike-to-cobra push-up	XPUDTt7	strength	腿部
plyo push up	plyo push up	Snj1wSv	strength	胸部
posterior step to overhead reach	posterior step to overhead reach	ErqK3UL	strength	核心
posterior tibialis stretch	posterior tibialis stretch	DEEqoI2	stretch	小腿
potty squat	potty squat	75Bgtjy	strength	核心
potty squat with support	potty squat with support	b63ZzGe	strength	腿部
power clean	power clean	SiWCcTN	strength	腿部
power point plank	power point plank	hCjGsRQ	strength	核心
Prisoner Half Sit-Up	Prisoner Half Sit-Up	mgejmGP	strength	核心
prone twist on stability ball	prone twist on stability ball	1IG6gVF	strength	核心
pull-in (on stability ball)	pull-in (on stability ball)	UQr48Oi	strength	核心
Pull-Up (Neutral Grip)	Pull-Up (Neutral Grip)	0V2YQjW	strength	背部
push and pull bodyweight	push and pull bodyweight	wXvUZC8	strength	胸部
push to run	push to run	PrQbjvB	cardio	全身
push up on bosu ball	push up on bosu ball	P7zSvul	strength	胸部
push-up (bosu ball)	push-up (bosu ball)	2kr2lWy	strength	胸部
push-up (on stability ball)	push-up (on stability ball)	tgryw5Y	strength	胸部
push-up (wall)	push-up (wall)	LEH9jxP	strength	胸部
push-up close-grip off dumbbell	push-up close-grip off dumbbell	KZXAtKQ	strength	手臂
push-up inside leg kick	push-up inside leg kick	0br45wL	strength	腿部
push-up medicine ball	push-up medicine ball	W8KAlkI	strength	胸部
push-up on lower arms	push-up on lower arms	1IFV9h3	strength	手臂
push-up plus	push-up plus	pvBMLHA	strength	胸部
push-up to side plank	push-up to side plank	KhHJ338	strength	核心
quads (bodyweight squat)	quads (bodyweight squat)	MDFxU4b	strength	腿部
quarter sit-up	quarter sit-up	enxnJcM	strength	核心
quick feet	quick feet	IBj3nsn	strength	腿部
raise single arm push-up	raise single arm push-up	13TpY4H	strength	胸部
后下斜臀桥	rear decline bridge	UpAlold	strength	腿部
rear deltoid stretch	rear deltoid stretch	xifhB5W	stretch	肩部
rear pull-up	rear pull-up	CbFSYC1	strength	背部
reclining big toe pose with rope	reclining big toe pose with rope	K5xgdvI	stretch	腿部
反卷腹	reverse crunch	nCU1Ekp	strength	核心
反双杠臂屈伸	reverse dip	NZ5Qqkz	strength	手臂
reverse hyper extension (on stability ball)	reverse hyper extension (on stability ball)	vM5YS2g	strength	腿部
reverse hyper on flat bench	reverse hyper on flat bench	OrETs32	strength	腿部
reverse plank with leg lift	reverse plank with leg lift	tFToB7l	strength	核心
Reverse-Grip Machine Lat Pulldown	Reverse-Grip Machine Lat Pulldown	AwAIlSo	strength	背部
Reverse-Grip Pull-Up	Reverse-Grip Pull-Up	YAk5dIw	strength	背部
ring dips	ring dips	ezTvXcr	strength	手臂
rocking frog stretch	rocking frog stretch	2Dk4xQV	stretch	腿部
rocky pull-up pulldown	rocky pull-up pulldown	cQ19bBP	strength	背部
roller back stretch	roller back stretch	isofgzg	stretch	背部
roller body saw	roller body saw	XeMvLgE	strength	核心
roller hip lat stretch	roller hip lat stretch	0L2KwtI	stretch	腿部
roller hip stretch	roller hip stretch	oMypNrz	stretch	腿部
roller reverse crunch	roller reverse crunch	SKXQAx3	strength	核心
Roller Seated Single Leg Shoulder Flexor Depressor Retractor	Roller Seated Single Leg Shoulder Flexor Depressor Retractor	CjETvlw	strength	胸部
roller side lat stretch	roller side lat stretch	c3Pfhti	stretch	背部
rope climb	rope climb	yaAxcQr	strength	背部
run	run	oLrKqDH	cardio	全身
run (equipment)	run (equipment)	y5p0H8a	cardio	全身
runners stretch	runners stretch	0mB6wHO	stretch	腿部
russian twist	russian twist	XVDdcoj	strength	核心
scapula dips	scapula dips	7xeukSt	strength	背部
scapula push-up	scapula push-up	gMyx3Qn	strength	胸部
scapular pull-up	scapular pull-up	uTBt1HV	strength	背部
Scissor Jumps	Scissor Jumps	Eh2v5Iu	cardio	全身
坐姿小腿拉伸	Seated Calf Stretch	17bqEXD	stretch	小腿
坐姿臀拉伸	seated glute stretch	DeDThfG	stretch	腿部
坐姿腿平举	seated leg raise	Hgs6Nl1	strength	核心
seated lower back stretch	seated lower back stretch	QFmz6ch	stretch	背部
seated piriformis stretch	seated piriformis stretch	QY39eBr	stretch	腿部
Seated Roller Shoulder Flexion And Retraction	Seated Roller Shoulder Flexion And Retraction	8coXSYU	strength	胸部
seated side crunch (wall)	seated side crunch (wall)	Y9hNPcN	strength	核心
seated wide angle pose sequence	seated wide angle pose sequence	HIgYKAB	stretch	腿部
self assisted inverse leg curl	self assisted inverse leg curl	E4PwJqI	strength	腿部
self assisted inverse leg curl (on floor)	self assisted inverse leg curl (on floor)	ZSY3MsL	strength	腿部
Semi Squat Jump	Semi Squat Jump	6FMU51h	cardio	全身
short stride run	short stride run	CcWEoWV	cardio	全身
shoulder grip pull-up	shoulder grip pull-up	YtgD7Xq	strength	背部
shoulder tap	shoulder tap	yRpV5TC	strength	核心
shoulder tap push-up	shoulder tap push-up	qEse6fe	strength	胸部
侧臀桥	side bridge	RKjH6Lt	strength	核心
side bridge hip abduction	side bridge hip abduction	WL4EmxJ	strength	腿部
side hip (on parallel bars)	side hip (on parallel bars)	jTkSc6o	strength	核心
side hip abduction	side hip abduction	7WaDzyL	strength	腿部
side push neck stretch	side push neck stretch	oQRJYkC	stretch	颈部
side push-up	side push-up	wpbD28t	strength	手臂
侧腕拉拉伸	side wrist pull stretch	UtmIqcI	stretch	前臂
Side-Lying Floor Stretch	Side-Lying Floor Stretch	jDOKRM5	stretch	背部
Side-Lying Hip Adduction	Side-Lying Hip Adduction	c8f5cSY	strength	腿部
side-to-side chin	side-to-side chin	BeReYBf	strength	背部
Side-To-Side Toe Touch	Side-To-Side Toe Touch	WCAvOfC	strength	核心
single arm push-up	single arm push-up	MUic5zN	strength	胸部
single leg bridge with outstretched leg	single leg bridge with outstretched leg	rmEukuS	stretch	腿部
single leg calf raise (on a dumbbell)	single leg calf raise (on a dumbbell)	DICPHtq	strength	小腿
single leg platform slide	single leg platform slide	LNE3wfo	strength	腿部
Single Leg Squat (Pistol)	Single Leg Squat (Pistol)	nqs5HGV	strength	腿部
Single-Arm Against Wall	Single-Arm Against Wall	Rsxr3xl	strength	背部
Single-Arm Bent-Over Cable Lateral Raise	Single-Arm Bent-Over Cable Lateral Raise	dB07vDu	strength	胸部
Single-Arm Cable Rope Preacher Curl	Single-Arm Cable Rope Preacher Curl	4hATdoB	strength	手臂
Single-Arm Chin-Up	Single-Arm Chin-Up	HjdqmZa	strength	背部
Single-Arm Dip	Single-Arm Dip	FAoIFMw	strength	手臂
Single-Arm Dumbbell Bent-Over Row	Single-Arm Dumbbell Bent-Over Row	v2DfH14	strength	背部
Single-Arm Kettlebell Overhead Press	Single-Arm Kettlebell Overhead Press	kuXhl0o	strength	肩部
Single-Arm Slam (With Medicine Ball)	Single-Arm Slam (With Medicine Ball)	jCrtE9b	strength	核心
Single-Arm Towel Row	Single-Arm Towel Row	bKWbrTA	strength	背部
Single-Leg Donkey Calf Raise	Single-Leg Donkey Calf Raise	A2upspL	strength	小腿
Single-Leg Floor Calf Raise	Single-Leg Floor Calf Raise	0jp9Rlz	strength	小腿
Single-Leg Squat	Single-Leg Squat	C31LMnP	strength	腿部
sissy squat	sissy squat	DoEYq4s	strength	腿部
sit-up with arms on chest	sit-up with arms on chest	6ZCiYWQ	strength	核心
skater hops	skater hops	zfNHMN9	cardio	全身
ski ergometer	ski ergometer	vpQaQkH	strength	手臂
ski step	ski step	5MRH8H2	cardio	全身
skin the cat	skin the cat	MSfvriJ	strength	背部
Sled 45 Degrees Single-Leg Press	Sled 45 Degrees Single-Leg Press	4H86mXM	strength	腿部
倒蹬小腿推举	sled 45° calf press	qCNVnaU	strength	小腿
倒蹬腿推举	Sled 45° Leg Press	2Qh2J1e	strength	腿部
sled 45° leg press (back pov)	sled 45° leg press (back pov)	yn2lLSI	strength	腿部
倒蹬腿宽推举	sled 45° leg wide press	p0OCXGb	strength	腿部
sled calf press on leg press	sled calf press on leg press	ykHcWme	strength	小腿
sled closer hack squat	sled closer hack squat	gf3ZjB9	strength	腿部
sled forward angled calf raise	sled forward angled calf raise	XDOiFns	strength	小腿
sled hack squat	sled hack squat	Qa55kX1	strength	腿部
倒蹬俯卧小腿推举	sled lying calf press	g376LuL	strength	小腿
倒蹬俯卧深蹲	sled lying squat	9n2149Z	strength	腿部
Sled Single-Leg Calf Press On Leg Press	Sled Single-Leg Calf Press On Leg Press	Dx2RIva	strength	小腿
sledge hammer	sledge hammer	REXmfVC	strength	核心
史密斯背耸肩	smith back shrug	MzNnwx9	strength	背部
smith behind neck press	smith behind neck press	Gpn4ADc	strength	肩部
史密斯卧推推举	smith bench press	trqKQv2	strength	胸部
smith bent knee good morning	smith bent knee good morning	1bQkKZK	strength	腿部
史密斯屈越划船	smith bent over row	5lE7XRz	strength	背部
smith chair squat	smith chair squat	Gu2rNJd	strength	腿部
smith close-grip bench press	smith close-grip bench press	C8Crfa4	strength	手臂
史密斯硬拉	smith deadlift	UfePqpx	strength	腿部
史密斯下斜卧推推举	smith decline bench press	ETZfAbZ	strength	胸部
smith decline reverse-grip press	smith decline reverse-grip press	MY9P1WA	strength	胸部
smith front squat (clean grip)	smith front squat (clean grip)	lFhb2Rw	strength	腿部
smith full squat	smith full squat	NNoHCEA	strength	腿部
smith hack squat	smith hack squat	ZuPXtCK	strength	腿部
史密斯髋平举	smith hip raise	CqhoytW	strength	核心
史密斯上斜卧推推举	smith incline bench press	5v7KYld	strength	胸部
smith incline reverse-grip press	smith incline reverse-grip press	78VqWQK	strength	胸部
smith incline shoulder raises	smith incline shoulder raises	ayAHcEm	strength	胸部
史密斯腿推举	smith leg press	7zdxRTl	strength	腿部
smith low bar squat	smith low bar squat	RGLscZM	strength	腿部
史密斯器械肱二头肌弯举	Smith Machine Biceps Curl	zILLZ98	strength	手臂
Smith Machine Decline Close-Grip Bench Press	Smith Machine Decline Close-Grip Bench Press	yB9SvIF	strength	手臂
史密斯器械上斜肱三头肌伸展	Smith Machine Incline Triceps Extension	7WcQgkm	strength	手臂
Smith Machine Reverse Decline Close-Grip Bench Press	Smith Machine Reverse Decline Close-Grip Bench Press	Gu2ENkm	strength	胸部
smith narrow row	smith narrow row	JGKowMS	strength	背部
smith rear delt row	smith rear delt row	nFUwqG6	strength	肩部
smith reverse calf raises	smith reverse calf raises	Lsqrgh4	strength	小腿
Smith Reverse-Grip Bent Over Row	Smith Reverse-Grip Bent Over Row	aaxA3cm	strength	背部
smith reverse-grip press	smith reverse-grip press	zK8Fu1W	strength	胸部
史密斯坐姿肩推举	smith seated shoulder press	MRaFiZP	strength	肩部
Smith Seated Single-Leg Calf Raise	Smith Seated Single-Leg Calf Raise	0S75mYG	strength	小腿
史密斯坐姿腕弯举	smith seated wrist curl	B6dAO1t	strength	前臂
史密斯肩推举	smith shoulder press	903mzG8	strength	肩部
史密斯耸肩	smith shrug	OUQ0ZyW	strength	背部
smith single leg split squat	smith single leg split squat	wWFspEi	strength	腿部
Smith Single-Arm Row	Smith Single-Arm Row	Q4DSJPC	strength	背部
Smith Single-Leg Floor Calf Raise	Smith Single-Leg Floor Calf Raise	9GXrTE6	strength	小腿
smith sprint lunge	smith sprint lunge	HsjbB1z	strength	腿部
史密斯深蹲	smith squat	jFtipLl	strength	腿部
史密斯站姿背腕弯举	smith standing back wrist curl	hfmQ0Tz	strength	前臂
smith standing behind head military press	smith standing behind head military press	ht8xDrP	strength	肩部
史密斯站姿腿小腿平举	smith standing leg calf raise	6MaEjVA	strength	小腿
smith standing military press	smith standing military press	jjUPrze	strength	肩部
smith sumo squat	smith sumo squat	dzz6BiV	strength	腿部
smith toe raise	smith toe raise	Y4QlY8z	strength	小腿
smith upright row	smith upright row	1DN3iz4	strength	肩部
Smith Wide-Grip Bench Press	Smith Wide-Grip Bench Press	zoOvPcx	strength	胸部
Smith Wide-Grip Decline Bench Press	Smith Wide-Grip Decline Bench Press	wi2H9QX	strength	胸部
snatch pull	snatch pull	dG5Smob	strength	腿部
spell caster	spell caster	p9cCe2r	strength	核心
sphinx	sphinx	DIVyqrU	strength	背部
spider crawl push up	spider crawl push up	P9GFBME	strength	腿部
spine stretch	spine stretch	JbC2iaV	stretch	背部
spine twist	spine twist	2jl9K55	strength	核心
split squats	split squats	9E25EOx	strength	腿部
squat jerk	squat jerk	IMRsOCn	strength	腿部
squat on bosu ball	squat on bosu ball	T2fA5Ir	strength	腿部
squat to overhead reach	squat to overhead reach	QChZi3x	strength	腿部
squat to overhead reach with twist	squat to overhead reach with twist	5BZHW9s	strength	腿部
stability ball crunch (full range hands behind head)	stability ball crunch (full range hands behind head)	Gn5FwYT	strength	核心
stalder press	stalder press	zd4P4B2	strength	手臂
standing archer	standing archer	JF8AkMX	strength	背部
standing behind neck press	standing behind neck press	xDh0lJr	strength	肩部
standing calf raise (on a staircase)	standing calf raise (on a staircase)	6HmFgmx	strength	小腿
standing calves	standing calves	XIHEoCG	strength	小腿
standing calves calf stretch	standing calves calf stretch	qOKcgVP	stretch	小腿
standing hamstring and calf stretch with strap	standing hamstring and calf stretch with strap	xTjr103	stretch	腿部
standing pelvic tilt	standing pelvic tilt	cuKYxhu	strength	背部
站姿单腿弯举	standing single leg curl	C5jncD2	strength	腿部
Standing Toe Touch	Standing Toe Touch	BbfB8Gb	strength	腿部
Standing Wheel Rollout	Standing Wheel Rollout	KtRomty	strength	核心
Star Jump	Star Jump	HtfCpfi	cardio	全身
stationary bike run	stationary bike run	H1PESYI	cardio	全身
stationary bike walk	stationary bike walk	a8VDgLw	cardio	全身
straddle maltese	straddle maltese	HfqciZF	strength	核心
straddle planche	straddle planche	BL3GHeY	strength	核心
Straight-Leg Outer Hip Abductor	Straight-Leg Outer Hip Abductor	mQ1tBXn	strength	腿部
superman push-up	superman push-up	4GqRrAk	strength	胸部
suspended abdominal fallout	suspended abdominal fallout	HZgQPxh	strength	核心
suspended push-up	suspended push-up	IaGQCrC	strength	胸部
suspended reverse crunch	suspended reverse crunch	R1WYG5D	strength	核心
suspended row	suspended row	4OaumBr	strength	背部
suspended split squat	suspended split squat	QpXqiq8	strength	腿部
Swimmer Kicks	Swimmer Kicks	SP3hUez	strength	腿部
swing 360	swing 360	tnaj0mT	cardio	全身
three bench dip	three bench dip	DQ0cqkT	strength	手臂
tire flip	tire flip	oZjMu1t	strength	腿部
trap bar deadlift	trap bar deadlift	jQGwmxN	strength	腿部
肱三头肌双杠臂屈伸	triceps dip	X6C6i5Y	strength	手臂
肱三头肌双杠臂屈伸卧推腿	triceps dip (bench leg)	VuoerH0	strength	手臂
triceps dip (between benches)	triceps dip (between benches)	9ZGnq1w	strength	手臂
triceps dips floor	triceps dips floor	7aVz15j	strength	手臂
肱三头肌推举	triceps press	fSrPP6B	strength	手臂
肱三头肌拉伸	triceps stretch	uOV3Itw	stretch	手臂
tuck crunch	tuck crunch	BMMolZ3	strength	核心
twin handle parallel grip lat pulldown	twin handle parallel grip lat pulldown	rkg41Fb	strength	背部
twist hip lift	twist hip lift	AX1kB0o	strength	腿部
Twisted Leg Raise	Twisted Leg Raise	6Wr0F3W	strength	核心
Two Toe Touch	Two Toe Touch	p195zsJ	strength	背部
upper back stretch	upper back stretch	GSDioYu	stretch	背部
upward facing dog	upward facing dog	01qpYSe	strength	背部
v-sit on floor	v-sit on floor	ZuXu4Eq	strength	核心
vertical leg raise (on parallel bars)	vertical leg raise (on parallel bars)	ZNgOYQU	strength	核心
walk elliptical cross trainer	walk elliptical cross trainer	PCUYOMs	cardio	全身
walking high knees lunge	walking high knees lunge	J9zIWig	cardio	全身
walking lunge	walking lunge	IZVHb27	strength	腿部
walking on incline treadmill	walking on incline treadmill	rjiM4L3	cardio	全身
walking on stepmill	walking on stepmill	j9Q5crt	cardio	全身
负重卧推双杠臂屈伸	weighted bench dip	MU9HnE7	strength	手臂
Weighted Close-Grip Chin-Up On Dip Cage	Weighted Close-Grip Chin-Up On Dip Cage	Gk1r408	strength	背部
Weighted Cossack Squats	Weighted Cossack Squats	GWoKnIm	strength	腿部
负重卷腹	weighted crunch	s8nrDXF	strength	核心
weighted decline sit-up	weighted decline sit-up	EZeDVzO	strength	核心
weighted donkey calf raise	weighted donkey calf raise	LmaFNZS	strength	小腿
weighted drop push up	weighted drop push up	PSlvNMs	strength	胸部
负重前平板支撑	weighted front plank	VBAWRPG	strength	核心
负重前平举	weighted front raise	e4aFmFY	strength	肩部
weighted hanging leg-hip raise	weighted hanging leg-hip raise	QOA0FD0	strength	核心
weighted hyperextension (on stability ball)	weighted hyperextension (on stability ball)	8urJS9b	strength	背部
weighted kneeling step with swing	weighted kneeling step with swing	7uFJuXp	strength	肩部
weighted lunge with swing	weighted lunge with swing	5WiFcYk	strength	腿部
weighted muscle up	weighted muscle up	JsOV1SU	strength	背部
weighted muscle up (on bar)	weighted muscle up (on bar)	MCkqdKE	strength	背部
Weighted One Hand Pull-Up	Weighted One Hand Pull-Up	fXfqg1E	strength	背部
weighted overhead crunch (on stability ball)	weighted overhead crunch (on stability ball)	xmM75XG	strength	核心
weighted pull-up	weighted pull-up	HMzLjXx	strength	背部
weighted round arm	weighted round arm	VLYXo8S	strength	肩部
weighted russian twist	weighted russian twist	fZFZ704	strength	核心
weighted russian twist (legs up)	weighted russian twist (legs up)	WU9BLIs	strength	核心
Weighted Seated Biceps Curl (On Stability Ball)	Weighted Seated Biceps Curl (On Stability Ball)	b4b6afT	strength	手臂
weighted seated twist (on stability ball)	weighted seated twist (on stability ball)	s34Y4LR	strength	核心
weighted side bend (on stability ball)	weighted side bend (on stability ball)	6bOA1Oi	strength	核心
weighted sissy squat	weighted sissy squat	0lQnxMZ	strength	腿部
负重深蹲	weighted squat	JZuApnB	strength	腿部
负重站姿弯举	weighted standing curl	M5Y7GPg	strength	手臂
weighted standing hand squeeze	weighted standing hand squeeze	bjqbauy	strength	前臂
weighted straight bar dip	weighted straight bar dip	F56Xpw3	strength	胸部
负重拉伸箭步蹲	weighted stretch lunge	13VW2VO	stretch	腿部
weighted svend press	weighted svend press	I1OBLnn	strength	胸部
weighted three bench dips	weighted three bench dips	gtO1ErP	strength	手臂
weighted triceps dip on high parallel bars	weighted triceps dip on high parallel bars	K1vlode	strength	手臂
Weighted Triceps Dips	Weighted Triceps Dips	bZq4bwK	strength	手臂
wheel rollout	wheel rollout	NAgVB3t	strength	核心
wheel run	wheel run	km2Ljzj	cardio	全身
wide-grip chest dip on high parallel bars	wide-grip chest dip on high parallel bars	FSF9WOs	strength	胸部
Wide-Grip Pull-Up	Wide-Grip Pull-Up	Qqi7bko	strength	背部
Wide-Grip Rear Pull-Up	Wide-Grip Rear Pull-Up	OYFhXVD	strength	背部
wind sprints	wind sprints	Qoujh3Q	strength	核心
world greatest stretch	world greatest stretch	DFGXwZr	stretch	腿部
wrist circles	wrist circles	2zNKRUB	strength	前臂
wrist rollerer	wrist rollerer	bd5b860	strength	前臂
''';

/// 一行：中文名 / 英文名 / 目录 id / 分类 / 肌群
class CatalogExerciseRow {
  final String name;
  final String nameEn;
  final String catalogId;
  final String category;
  final String muscleGroup;

  const CatalogExerciseRow(
    this.name,
    this.nameEn,
    this.catalogId,
    this.category,
    this.muscleGroup,
  );
}

List<CatalogExerciseRow>? _parsed;

/// 解析一次，之后走内存（1462 行、约 100 KB，解析是一次性的）
List<CatalogExerciseRow> catalogLibraryRows() {
  final cached = _parsed;
  if (cached != null) return cached;

  final rows = <CatalogExerciseRow>[];
  for (final line in kCatalogLibraryRaw.split('\n')) {
    if (line.isEmpty) continue;
    final parts = line.split('\t');
    if (parts.length < 5) continue;
    rows.add(CatalogExerciseRow(
      parts[0],
      parts[1],
      parts[2],
      parts[3],
      parts[4],
    ));
  }
  return _parsed = rows;
}

/// 名字 → 目录 id：导入的动作一眼就能找到示范，不用再拆词匹配
Map<String, String>? _byName;

Map<String, String> catalogLibraryIdByName() {
  final cached = _byName;
  if (cached != null) return cached;
  return _byName = {
    for (final r in catalogLibraryRows()) r.name: r.catalogId,
  };
}
