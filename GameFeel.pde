// Game feel layer: screen shake, hitstop, flashes, screen transitions, overlay
// pop-ins, floating text, ring pulses and pointer cursors.
// Everything here is presentation only. Model timers and hit tests never read it,
// so a frozen or shaken frame cannot change the outcome of an input.

// ---- Easing -----------------------------------------------------------------
float easeOutCubic(float t){t=constrain(t,0,1);return 1-(1-t)*(1-t)*(1-t);}
float easeInOutSine(float t){t=constrain(t,0,1);return .5-.5*cos(PI*t);}
float easeOutBack(float t){t=constrain(t,0,1);float c1=1.70158,c3=c1+1,u=t-1;return 1+c3*u*u*u+c1*u*u;}
float easeOutElastic(float t){
  t=constrain(t,0,1);if(t==0||t==1)return t;
  return pow(2,-10*t)*sin((t*10-.75)*TWO_PI/3)+1;
}
// Frame-rate independent exponential smoothing toward a target.
float approach(float value,float target,float ratePerSecond,float dt){return lerp(value,target,1-exp(-ratePerSecond*dt));}

// Damped spring used for squash-and-stretch and procedural tilt.
class Spring {
  float value,velocity,target,stiffness,damping;
  Spring(float start,float k,float d){value=start;target=start;stiffness=k;damping=d;}
  void update(float dt){
    if(dt<=0)return;
    // Sub-step so a long frame cannot make the spring explode.
    int steps=max(1,ceil(dt/.008));float h=dt/steps;
    for(int i=0;i<steps;i++){
      float accel=stiffness*(target-value)-damping*velocity;
      velocity+=accel*h;value+=velocity*h;
    }
  }
  // Offscreen test renders never accumulate motion: kicks only count on live frames.
  void kick(float impulse){if(liveFrame())velocity+=impulse;}
  void snap(float v){value=v;target=v;velocity=0;}
}

// ---- Live-frame gate --------------------------------------------------------
// Processing increments frameCount after each real frame. Offscreen test renders
// call draw() directly at frame 0, so time-based overlays stay out of their pixels.
boolean liveFrame(){return frameCount>0;}

// ---- Visual clock and hitstop -------------------------------------------------
int hitstopUntil=0;
float feelDt=0;
void hitstop(int ms){if(vfxAmount<=0)return;hitstopUntil=max(hitstopUntil,millis()+ms);}
boolean frozen(){return millis()<hitstopUntil;}

// ---- Screen shake (trauma model) ---------------------------------------------
float shakeTrauma=0,shakeX=0,shakeY=0,shakeRot=0;
void addShake(float amount){if(vfxAmount<=0)return;shakeTrauma=constrain(shakeTrauma+amount,0,1);}
void updateShake(float dt){
  shakeTrauma=max(0,shakeTrauma-dt*1.9);
  float s=shakeTrauma*shakeTrauma*vfxAmount,time=millis()*.001;
  shakeX=(noise(time*24,1.3)-.5)*2*16*s;
  shakeY=(noise(time*24,7.1)-.5)*2*11*s;
  shakeRot=(noise(time*24,13.7)-.5)*2*.014*s;
}
boolean shaking(){return liveFrame()&&(abs(shakeX)>.05||abs(shakeY)>.05||abs(shakeRot)>.0001);}
void beginShake(){
  pushMatrix();
  if(!shaking())return;
  // Scale slightly so the shaken canvas never reveals its own edge.
  float pad=1+(abs(shakeX)+abs(shakeY))/520+abs(shakeRot)*1.2;
  translate(GAME_WIDTH/2+shakeX,GAME_HEIGHT/2+shakeY);rotate(shakeRot);scale(pad);translate(-GAME_WIDTH/2,-GAME_HEIGHT/2);
}
void endShake(){popMatrix();}

// ---- Full-screen flash --------------------------------------------------------
float flashAlpha=0;int flashInk=0xffffffff;
void flash(int ink,float alpha){if(vfxAmount<=0)return;flashInk=ink;flashAlpha=max(flashAlpha,alpha*vfxAmount);}
void drawFlash(float dt){
  if(flashAlpha<=.01||!liveFrame()){flashAlpha=0;return;}
  pushStyle();noStroke();fill(flashInk,255*flashAlpha);rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();
  flashAlpha=approach(flashAlpha,0,9,dt);
}

// ---- Screen transitions -----------------------------------------------------
int feelScreen=-1,screenChangedAt=0;
boolean transitionActive=false;
final int TRANSITION_MS=260;
void trackScreenTransition(){
  if(screen==feelScreen)return;
  int previous=feelScreen;feelScreen=screen;screenChangedAt=millis();
  if(previous<0||!liveFrame())return;
  // Result screens and the folder-opening sequence animate their own entrance.
  boolean ownEntrance=screen==CONGRATS||screen==TIME_UP||screen==COOK_SUCCESS||screen==COOK_TIMEOUT||screen==OPEN_FOLDER||(screen==PAPERS&&previous==OPEN_FOLDER);
  transitionActive=!ownEntrance;
  if(screen==TIME_UP||screen==COOK_TIMEOUT){playSfx(SFX_WRONG,0);addShake(.35);}
}
void drawScreenTransition(){
  if(!transitionActive||!liveFrame())return;
  float t=(millis()-screenChangedAt)/(float)TRANSITION_MS;
  if(t>=1){transitionActive=false;return;}
  // A soft ink veil that lifts from the centre outwards.
  float a=1-easeOutCubic(t);
  pushStyle();noStroke();fill(INK,235*a);rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();
}

// ---- Overlay pop-in ------------------------------------------------------------
boolean overlayWasOpen=false;int overlayOpenedAt=0;
boolean anyOverlayOpen(){
  return paused||showHelp||kitchenPaused||(screen==GAME&&checklistExpanded)||confirmProgressReset||mealHelp||(screen==LEVEL3_ENTRY&&meal.paused)||kitchenNote||kitchenStorage>=0||kitchenStove;
}
void trackOverlay(){
  boolean open=anyOverlayOpen();
  if(open&&!overlayWasOpen){overlayOpenedAt=millis();if(liveFrame())playSfx(SFX_POP,0);}
  overlayWasOpen=open;
}
// Scale a panel in around its centre with a little overshoot.
void beginPopIn(float cx,float cy){
  pushMatrix();
  if(!liveFrame())return;
  float t=(millis()-overlayOpenedAt)/190.0;if(t>=1)return;
  float s=lerp(.9,1,easeOutBack(t));
  translate(cx,cy);scale(s);translate(-cx,-cy);
}
void endPopIn(){popMatrix();}
float overlayFade(){if(!liveFrame())return 1;return easeOutCubic((millis()-overlayOpenedAt)/160.0);}

// ---- Floating text --------------------------------------------------------------
class FloatText {
  String text;float x,y,age=0,life;int ink;float size;
  FloatText(String s,float px,float py,int c,float sz,float l){text=s;x=px;y=py;ink=c;size=sz;life=l;}
}
ArrayList<FloatText> floatTexts=new ArrayList<FloatText>();
void floatText(String message,float x,float y,int ink){floatText(message,x,y,ink,26);}
void floatText(String message,float x,float y,int ink,float size){
  if(vfxAmount<=0||message==null||message.isEmpty())return;
  if(floatTexts.size()>=10)floatTexts.remove(0);
  floatTexts.add(new FloatText(tr(message),x,y,ink,size,1.05));
}
void drawFloatTexts(float dt){
  if(floatTexts.isEmpty())return;
  pushStyle();textFont(headingFont);textAlign(CENTER,CENTER);
  for(int i=floatTexts.size()-1;i>=0;i--){
    FloatText f=floatTexts.get(i);f.age+=dt;
    if(f.age>=f.life){floatTexts.remove(i);continue;}
    float t=f.age/f.life,pop=easeOutBack(min(1,t*4.5)),alpha=t<.7?1:1-(t-.7)/.3;
    float y=f.y-46*easeOutCubic(t);
    textSize(max(1,f.size*pop));
    // A four-way ink outline keeps the popup legible on any backdrop.
    fill(INK,230*alpha);for(int dx=-2;dx<=2;dx+=4)for(int dy=-2;dy<=2;dy+=4)text(f.text,f.x+dx,y+dy);
    fill(f.ink,255*alpha);text(f.text,f.x,y);
  }
  popStyle();
}

// ---- Ring pulses -----------------------------------------------------------------
class RingPulse {
  float x,y,age=0,life,radius;int ink;
  RingPulse(float px,float py,float r,int c,float l){x=px;y=py;radius=r;ink=c;life=l;}
}
ArrayList<RingPulse> ringPulses=new ArrayList<RingPulse>();
void ringPulse(float x,float y,float radius,int ink){
  if(vfxAmount<=0)return;
  if(ringPulses.size()>=8)ringPulses.remove(0);
  ringPulses.add(new RingPulse(x,y,radius,ink,.42));
}
void drawRingPulses(float dt){
  if(ringPulses.isEmpty())return;
  pushStyle();noFill();
  for(int i=ringPulses.size()-1;i>=0;i--){
    RingPulse r=ringPulses.get(i);r.age+=dt;
    if(r.age>=r.life){ringPulses.remove(i);continue;}
    float t=r.age/r.life,radius=r.radius*easeOutCubic(t);
    stroke(r.ink,220*(1-t)*vfxAmount);strokeWeight(7*(1-t)+1);ellipse(r.x,r.y,radius*2,radius*2);
  }
  popStyle();
}
void clearFeel(){floatTexts.clear();ringPulses.clear();shakeTrauma=0;flashAlpha=0;hitstopUntil=0;}

// ---- Pointer cursor -----------------------------------------------------------------
int wantedCursor=ARROW,appliedCursor=-1;
void wantHandCursor(){wantedCursor=HAND;}
void applyCursor(){
  int want=wantedCursor;wantedCursor=ARROW;
  if(!liveFrame()||surface==null||want==appliedCursor)return;
  try{cursor(want);appliedCursor=want;}catch(Exception unavailable){appliedCursor=want;}
}

// ---- Per-frame driver ------------------------------------------------------------
// Called once from draw() before any scene is painted.
void updateFeel(int delta){
  float dt=min(delta,100)/1000.0;
  feelDt=frozen()?0:dt;
  updateShake(dt);
  trackScreenTransition();
  trackOverlay();
}
// Called after the scene so popups and rings render above gameplay.
void drawFeelOverlays(){
  if(vfxAmount<=0){floatTexts.clear();ringPulses.clear();return;}
  if(paused||showHelp||kitchenPaused||(screen==LEVEL3_ENTRY&&meal.paused))return;
  drawRingPulses(feelDt);drawFloatTexts(feelDt);
}
