-- Unidades: studs, segundos e graus. Altura do pivô relativa à sola do R6.
return {
 Version="0.2.1", Test=true, Group="RushIt_010_Runners",
 Rig={Foot=3,Width=1.72,Height=5,Low=2.24,Floor=.64,Snap=.33},
 Run={Walk=16,Start=24,Sprint=36,Limit=52,Boost=65,Accel=86,Build=31,Brake=65,Coast=16,Turn=13,AirTurn=3.7,AirAccel=27,Slope=36},
 Jump={Up=52,Coyote=.12,Buffer=.12,SlideBonus=3,Terminal=135},
 Input={SlideBuffer=.115,DashBuffer=.10,MaxAge=.12},
 Slide={Min=20,Time=1.1,Cool=.4,Push=4,Friction=11,Turn=1.65},
 Dash={Speed=58,Time=.18,Cool=.9,AirSpeed=60,AirTime=.22,AirGravity=.18,Lift=8},
 Wall={Reach=1.92,Gap=1.29,Min=22,Slow=28,Fast=45,Time=1.4,Gravity=.135,Slide=.94,
  Drop=17,Out=30,Up=53,Detach=.21,Rest=.38,Recharge=.18,Jumps=4,Runs=4,Tilt=27},
 Climb={Vault=3.5,Min=18,Depth=4.6,Reach=4.9,Mantle=5.65,Time=.49},
 Land={Light=.105,Heavy=.225,Hard=60,Roll= .44,Window=.265,RollMin=43},
 Camera={Base=70,Sprint=80,Fast=88,Dash=94,Tilt=7.5,Sensitivity=1,Shake=1,Bank=1,FovScale=1,Lines=1},
 Net={Rate=23,Burst=32,Check=.10,Grace=.31,Distance=220},
 Course={Level=96,Spacing=56,Recovery=48,Names={"CORRIDA","SALTOS","SLIDE","PAREDES","VAULT + MANTLE","COMBO","QUEDA"}},
}
