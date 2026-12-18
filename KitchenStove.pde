// Level 2 hands-on cooking: open the stove, press its power button to light the
// burner, and chop stroke by stroke. The model still owns timing and recipe order.

// ---- Stove close-up -----------------------------------------------------------------
// The close-up art (1306 x 816) is drawn into STOVE_VIEW. Burner and control positions
// below are measured on that art and mapped into the same rectangle.
final float[] STOVE_VIEW={160,90,960,600};
final float STOVE_BURNER_X=578,STOVE_BURNER_Y=327,STOVE_BURNER_R=62;
final float STOVE_POWER_X=594,STOVE_POWER_Y=476,STOVE_POWER_R=18;
final float[] STOVE_DISPLAY={627,462,75,29};
int kitchenStoveOpenedAt=-99999,kitchenStoveDoneAt=0,kitchenStoveLitAt=-99999;

void openKitchenStove(){kitchenStove=true;kitchenStoveOpenedAt=millis();kitchenStoveDoneAt=0;}
boolean stoveHeatPending(){CookingModel.Action a=cooking.action();return a!=null&&a.mode==CookingModel.Mode.HEAT&&!cooking.heating;}
// The cookware sitting on the burner, if any.
String stoveCookware(){
  if("stove".equals(cooking.equipment.get("pot")))return "pot";
  if("stove".equals(cooking.equipment.get("pan")))return "pan";
  return "";
}
// What is cooking, so the close-up shows sauce, oil, water or buns rather than an empty pan.
String stoveFood(){CookingModel.Action a=cooking.action();return a!=null&&a.mode==CookingModel.Mode.HEAT?a.output:"";}
int stoveFoodInk(String food){
  if(food.equals("cooked_sauce"))return 0xffb2452f;
  if(food.equals("boiled_pasta"))return 0xff9cc9dc;
  if(food.equals("fruit_filling"))return 0xffe59a3a;
  if(food.equals("toasted_buns"))return 0xffd9a35f;
  if(food.equals("cooked_patty"))return 0xffd9a347;
  return 0xffe5b443; // oil, and anything frying in it
}
// 0 when the burner is off, rising to 1 as the coil heats up.
float stoveHeatGlow(){
  if(cooking.heating)return liveFrame()?constrain((millis()-kitchenStoveLitAt)/450.0,0,1):1;
  if(kitchenStoveDoneAt>0&&liveFrame())return constrain(1-(millis()-kitchenStoveDoneAt)/500.0,0,1);
  return 0;
}
void drawTopDownCookware(String ware,float cx,float cy,float r,float heat){
  pushStyle();stroke(0xff17140c);strokeWeight(3);fill(0xff2b2f33);
  if(ware.equals("pan"))rect(cx-r-78,cy-10,84,20,7);
  else{rect(cx-r-18,cy-9,24,18,5);rect(cx+r-6,cy-9,24,18,5);}
  fill(0xff5a6168);ellipse(cx,cy,2*r,2*r);noStroke();fill(0xff393e44);ellipse(cx,cy,2*r-14,2*r-14);
  String food=stoveFood();
  boolean filled=!food.isEmpty()||cooking.contents.containsKey(ware)||(ware.equals("pan")&&cooking.panHotOil);
  if(filled){
    int ink=stoveFoodInk(food);fill(ink,235);ellipse(cx,cy,2*r-24,2*r-24);
    fill(255,70);ellipse(cx-r*.28,cy-r*.3,r*.55,r*.22);
    if(food.equals("boiled_pasta")){stroke(0xfff3dfa0);strokeWeight(2.5);noFill();for(int i=0;i<6;i++)arc(cx-12+i*5,cy-4+(i%2)*8,40,26,PI*.1*i,PI*.1*i+PI*.9);noStroke();}
    else if(food.startsWith("fried_")||food.equals("cooked_patty")){fill(0xff9a5a2a);for(int i=0;i<3;i++)ellipse(cx-18+i*18,cy-4+(i%2)*10,24,16);}
    else if(food.equals("toasted_buns")){fill(0xffc88a45);ellipse(cx-16,cy,34,34);ellipse(cx+18,cy+4,34,34);}
    // Bubbles pop across the surface while it cooks.
    if(heat>0&&liveFrame()){
      for(int i=0;i<7;i++){float t=((millis()*.0011+i*.37)%1),a=i*2.39;float bx=cx+cos(a)*r*.48*((i%3+1)/3.0),by=cy+sin(a)*r*.38*((i%2+1)/2.0);
        noFill();stroke(255,200*(1-t)*heat);strokeWeight(1.6);ellipse(bx,by,3+9*t,3+9*t);noStroke();}
    }
  }
  popStyle();
}
void drawStoveCoilGlow(float cx,float cy,float r,float heat){
  if(heat<=0)return;
  pushStyle();noStroke();
  for(int i=4;i>=1;i--){fill(0xffff5a1f,(16+10*i)*heat);ellipse(cx,cy,2*r*(1+.12*i),2*r*(1+.12*i));}
  noFill();strokeWeight(5);
  float flicker=liveFrame()?.85+.15*sin(millis()*.02):1;
  for(int k=1;k<=4;k++){stroke(lerpColor(0xffa02a10,0xffffa040,heat*flicker),230*heat);ellipse(cx,cy,2*r*(.25+.19*k),2*r*(.25+.19*k));}
  popStyle();
}
void drawKitchenStove(){
  if(!stoveCloseupAttempted){stoveCloseupAttempted=true;stoveCloseup=asset("LEVEL2/Cook-ware/stove_clicked.jpg");}
  if(kitchenStoveDoneAt>0&&liveFrame()&&millis()-kitchenStoveDoneAt>800){kitchenStove=false;kitchenStoveDoneAt=0;return;}
  float open=liveFrame()?easeOutCubic((millis()-kitchenStoveOpenedAt)/280.0):1;
  pushStyle();noStroke();fill(INK,200*open);rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();
  // Zoom from the stove in the kitchen to the close-up.
  float[] from=kitchenStoveRect;
  float vx=lerp(from[0],STOVE_VIEW[0],open),vy=lerp(from[1],STOVE_VIEW[1],open),vw=lerp(from[2],STOVE_VIEW[2],open),vh=lerp(from[3],STOVE_VIEW[3],open);
  pushStyle();noStroke();fill(0,120*open);rect(vx+8,vy+12,vw,vh,10);popStyle();
  containImage(stoveCloseup,vx,vy,vw,vh);
  pushStyle();noFill();stroke(0xff17140c);strokeWeight(4);rect(vx,vy,vw,vh,6);popStyle();
  if(open<.98)return;
  float heat=stoveHeatGlow();String ware=stoveCookware();
  drawStoveCoilGlow(STOVE_BURNER_X,STOVE_BURNER_Y,STOVE_BURNER_R,heat);
  if(!ware.isEmpty())drawTopDownCookware(ware,STOVE_BURNER_X,STOVE_BURNER_Y,ware.equals("pot")?54:50,heat);
  // The display shows the remaining cooking time, or OFF.
  CookingModel.Action a=cooking.action();
  String readout=cooking.heating&&a!=null?nf(max(0,(a.duration-cooking.heatElapsed+999)/1000),1)+" s":kitchenStoveDoneAt>0?"DONE":"OFF";
  pushStyle();noStroke();fill(0xff1c2420);rect(STOVE_DISPLAY[0],STOVE_DISPLAY[1],STOVE_DISPLAY[2],STOVE_DISPLAY[3],3);
  textFont(headingFont);fittedLabel(readout,STOVE_DISPLAY[0]+STOVE_DISPLAY[2]/2,STOVE_DISPLAY[1]+STOVE_DISPLAY[3]/2,17,STOVE_DISPLAY[2]-8,cooking.heating?0xffff5a3a:0xff9a4a3a);popStyle();
  // Power button: pulses gold while it is the next thing to press.
  boolean pending=stoveHeatPending(),over=dist(mouseX,mouseY,STOVE_POWER_X,STOVE_POWER_Y)<=STOVE_POWER_R+12;
  pushStyle();noStroke();
  if(cooking.heating){fill(0xffff3a2a,90);ellipse(STOVE_POWER_X,STOVE_POWER_Y,58,58);fill(0xffff6a4a);ellipse(STOVE_POWER_X,STOVE_POWER_Y,26,26);}
  if(pending){
    if(over)wantHandCursor();
    float pulse=liveFrame()?.5+.5*sin(millis()*.009):1;
    noFill();stroke(GOLD,150+105*pulse);strokeWeight(over?5:3);ellipse(STOVE_POWER_X,STOVE_POWER_Y,52+10*pulse,52+10*pulse);
  }
  popStyle();
  // Header: what to do now.
  String line=pending?(ware.isEmpty()?"Put the cookware on the stove first.":"Press the red power button to turn on the burner."):cooking.heating?"Cooking... the burner turns off when it is done.":kitchenStoveDoneAt>0?"Done! The burner turned off.":"The burner is off.";
  pushStyle();noStroke();fill(0,90);rect(323,104,640,50,25);fill(0xffe8dcc7);stroke(0xff17140c);strokeWeight(3);rect(320,100,640,50,25);popStyle();
  fittedLabel(line,640,125,19,600,INK);
  if(cooking.heating&&a!=null){
    pushStyle();noStroke();fill(INK,180);rect(420,640,440,14,7);fill(0xffff7a3a);rect(420,640,440*cooking.heatElapsed/(float)a.duration,14,7);popStyle();
  }
  button("CLOSE",1005,116,155,44,true);
  // The cat's paw reaches for whatever the pointer points at in the close-up.
  boolean inside=hit(STOVE_VIEW[0],STOVE_VIEW[1],STOVE_VIEW[2],STOVE_VIEW[3]);
  drawKitchenRightHand(inside?mouseX:920,inside?mouseY+18:585);
}
boolean kitchenStoveMouse(){
  if(hit(1005,116,155,44)){kitchenStove=false;kitchenStoveDoneAt=0;return true;}
  if(dist(mouseX,mouseY,STOVE_POWER_X,STOVE_POWER_Y)<=STOVE_POWER_R+12*sensitivity){
    if(stoveHeatPending()){
      if(stoveCookware().isEmpty()&&!cooking.panHotOil){notifyPlayer("Put the cookware on the stove first.");return true;}
      if(cooking.startHeat()){kitchenStoveLitAt=millis();kitchenStoveDoneAt=0;playSfx(SFX_POP,4);playCookingSound(false);ringPulse(STOVE_POWER_X,STOVE_POWER_Y,40,0xffff6a3a);ringPulse(STOVE_BURNER_X,STOVE_BURNER_Y,STOVE_BURNER_R*1.3,0xffff8a3a);addShake(.05);}
    }else if(cooking.heating)notifyPlayer("The burner is already on.");
    return true;
  }
  return true;
}
// Called whenever cooking state changes: close the close-up once its heat is done.
void settleKitchenStove(){
  if(!kitchenStove||cooking.heating||stoveHeatPending())return;
  if(!liveFrame()){kitchenStove=false;kitchenStoveDoneAt=0;return;}
  if(kitchenStoveDoneAt==0){kitchenStoveDoneAt=millis();playSfx(SFX_STAR,0);}
}
// In the kitchen view the lit burner glows under the cookware with a progress bar.
void drawKitchenStoveHeat(){
  float heat=cooking.heating?1:0;if(heat<=0)return;
  float[] s=kitchenStoveRect;float cx=s[0]+s[2]/2,cy=s[1]+s[3]*.62;
  float flicker=liveFrame()?.8+.2*sin(millis()*.017):1;
  pushStyle();noStroke();for(int i=3;i>=1;i--){fill(0xffff5a1f,(22+14*i)*flicker);ellipse(cx,cy,110+34*i,18+8*i);}popStyle();
}
void drawKitchenHeatProgress(){
  CookingModel.Action a=cooking.action();if(!cooking.heating||a==null)return;
  float[] s=kitchenStoveRect;
  pushStyle();noStroke();fill(INK,220);rect(s[0]+10,s[1]+s[3]+8,s[2]-20,22,11);
  fill(0xffff7a3a);rect(s[0]+14,s[1]+s[3]+12,(s[2]-28)*cooking.heatElapsed/(float)a.duration,14,7);popStyle();
  fittedLabel("COOKING...",s[0]+s[2]/2,s[1]+s[3]+19,13,s[2]-30,CREAM);
}

// ---- Chopping --------------------------------------------------------------------------
int kitchenChopAt=-99999;
float[] kitchenChopArea(){float[] b=kitchenTarget("board");return new float[]{b[0]-20,b[1]-70,b[2]+40,b[3]+70};}
void kitchenChop(){
  if(!cooking.choppingByHand())return;
  float[] b=kitchenTarget("board");float cx=b[0]+b[2]/2,cy=b[1]+b[3]/2;
  CookingModel.Action a=cooking.action();String output=a.output;
  boolean last=cooking.chopStrokes+1>=CookingModel.CHOP_STROKES;
  if(!cooking.chop())return;
  kitchenChopAt=millis();playCookingSound(true);addShake(.05);
  float x=constrain(mouseX,b[0]+40,b[0]+b[2]-40);
  crumbs(x,cy-6,6,0xffe8c07a);
  if(last){ringPulse(cx,cy,b[2]*.55,GOLD);playSfx(SFX_DROP,0);burst(cx,cy,14,GOLD);floatText(preparedName(output),cx,cy-70,0xffb8f08a,22);}
  updateCookingState();
}
// Knife hovers over the board under the pointer and drops on each stroke; cuts stay visible.
void drawKitchenChopping(float[] target){
  float cx=target[0]+target[2]/2,cy=target[1]+target[3]/2;
  float left=target[0]+36,right=target[0]+target[2]-36;
  float x=liveFrame()&&hit(target[0]-20,target[1]-120,target[2]+40,target[3]+160)?constrain(mouseX,left,right):cx+20;
  float since=millis()-kitchenChopAt,down=liveFrame()?constrain(1-since/140.0,0,1):0;
  // Cuts across the food, one per stroke.
  pushStyle();stroke(0xffe8d3a8);strokeWeight(3);
  for(int i=0;i<cooking.chopStrokes;i++){float lx=cx-40+(i+1)*80.0/(CookingModel.CHOP_STROKES+1);line(lx,cy-26,lx+4,cy+22);}
  popStyle();
  // Stroke counter above the board.
  pushStyle();noStroke();
  for(int i=0;i<CookingModel.CHOP_STROKES;i++){float dx=target[0]+16+i*22;fill(0,90);ellipse(dx+1,target[1]-44,16,16);fill(i<cooking.chopStrokes?GOLD:0xffe8dcc7);ellipse(dx,target[1]-46,14,14);}
  popStyle();
  // The blade tip rests on the food when down and lifts between strokes.
  float y=cy+4-34*(1-down);
  wantHandCursor();
  drawPawWithTool("knife",x-30,y,-.1+.12*down);
}
