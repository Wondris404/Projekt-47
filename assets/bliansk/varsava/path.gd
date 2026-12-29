extends RefCounted
const END=384.
# chainage, lateral centre, half width, half depth
const PILES=[[32.,2.15,2.52,2.],[71.,-2.,2.4,1.9],[102.,0.,1.62,1.3],[147.,2.15,2.45,1.9],[190.,-1.6,2.4,1.9],[232.,0.,1.74,2.],[273.,2.22,2.35,1.8],[317.,-2.1,2.3,1.9],[356.,0.,1.45,1.6]]
var forks={102.:1.,232.:-1.,356.:1.}
const LANES={96:1,272:-1}
const HALF=6.
const LIMIT=11.5
func lane(x,d,margin=0.):
 for center in LANES:
  if x*LANES[center]>0 and absf(d-center)<HALF-margin:return center
 return -1
func fire(k):
 var x=(-1 if k%3==0 else 1)*(5.45 if k%4 else 6.3)
 var d=k*16.+9.
 var center=lane(x,d,-2.5)
 if center>=0:return Vector2(signf(x)*6.8,center-12.)
 return Vector2(x,d)
var boxes=[]
func _init():
 for row in PILES:boxes.append([row[0],row[1],row[2],row[3],"Sutiny"])
 for k in 3:boxes.append([17.+144*k,-5.75 if k%2==0 else 5.75,1.62,4.87,"Električka"])
 for k in 26:
  var f=fire(k)
  boxes.append([f.y,f.x,1.6,2.2,"Oheň"])
  for sign_x in [-1,1]:
   if lane(sign_x,k*16.+(4 if sign_x==1 else 11),-3.55)>=0:continue
   boxes.append([k*16.+(4 if sign_x==1 else 11),sign_x*(7.1 if k%3!=1 else 8.6),2.32,3.55,"Múr"])
func hit(x,z,r=.29):
 if absf(x)+r>=5.5:
  if lane(x,z,r)<0:return "Obrubník"
  if absf(x)+r>=LIMIT:return "Sutiny"
 for b in boxes:
  if absf(z-b[0])<b[3]+r and absf(x-b[1])<b[2]+r:return b[4]
 return ""
func path(z):
 var x=0.
 for b in PILES:
  var u=absf(z-b[0])
  if u>15:continue
  var s=signf(-b[1]) if b[1]!=0 else forks[b[0]]
  x=s*(2.67 if b[1]==0 else 1.94)*(1.-smoothstep(4.,15.,u))
 return x
func family_x(z,j):
 var x=path(z)
 return x+[-1.,0.,.85][j]*(1.-.316*absf(x))+.04*sin(z*.48+j)
