// Drag to turn through the four supplied views. Easing and a short dissolve keep
// the turn continuous; releasing settles on the nearest complete view.
String[] viewNames={"FRONT","RIGHT","BACK","LEFT"};
float avatarYaw=0,avatarTargetYaw=0,avatarLastMouseX=0;
boolean avatarDragging=false;

int avatarView(int quarter){return ((quarter%4)+4)%4;}
void setAvatarView(int view){
  catAngle=avatarView(view);avatarYaw=catAngle;avatarTargetYaw=catAngle;avatarDragging=false;
}
void advanceAvatarRotation(float deltaMs){
  float distance=avatarTargetYaw-avatarYaw;
  avatarYaw+=distance*(1-exp(-min(deltaMs,100)/65.0));
  if(abs(avatarTargetYaw-avatarYaw)<.001)avatarYaw=avatarTargetYaw;
  if(!avatarDragging&&avatarYaw==avatarTargetYaw){
    avatarYaw=avatarView(round(avatarYaw));avatarTargetYaw=avatarYaw;
  }
  catAngle=avatarView(round(avatarTargetYaw));
}
boolean beginAvatarDrag(){
  boolean over=screen==MENU?hit(60,190,254,383):screen==CUSTOMIZE&&wardrobeTab==0&&hit(875,190,330,315);
  if(!over)return false;
  avatarDragging=true;avatarLastMouseX=mouseX;avatarPressX=mouseX;return true;
}
void dragAvatar(){
  if(!avatarDragging)return;
  avatarTargetYaw+=(mouseX-avatarLastMouseX)/100.0;avatarLastMouseX=mouseX;
  catAngle=avatarView(round(avatarTargetYaw));
}
void finishAvatarDrag(){
  if(!avatarDragging)return;
  dragAvatar();avatarDragging=false;avatarTargetYaw=round(avatarTargetYaw);
  catAngle=avatarView(round(avatarTargetYaw));saveProgress();
  // A tap without a turn makes the cat hop and purr.
  if(abs(mouseX-avatarPressX)<5)avatarHop(true);
}
void rotationHint(float cx,float y){label("DRAG TO TURN",cx,y,12,CREAM);}
// Screens that animate the cat themselves draw their own ground shadow.
boolean avatarShadow=true;
void catPreview(float cx,float bottom,float h){
  boolean alive=liveFrame()&&vfxAmount>0;
  float hopY=0,squashX=1,squashY=1,lean=0,breathe=1;
  if(alive){
    float[] pose=avatarHopPose();hopY=pose[0]*h;squashX=pose[1];squashY=pose[2];
    lean=avatarLean;breathe=1+.012*sin(avatarIdleMs*.0042)*vfxAmount;
    // Contact shadow shrinks while the cat is in the air.
    float air=constrain(-hopY/(h*.12),0,1);
    if(avatarShadow){pushStyle();noStroke();fill(0,70*(1-.5*air));ellipse(cx,bottom-3,h*.62*(1-.25*air),h*.075*(1-.25*air));popStyle();}
    pushMatrix();translate(cx,bottom);rotate(lean);scale(squashX,squashY*breathe);translate(-cx,-bottom+hopY);
  }
  float yaw=avatarYaw;int first=floor(yaw);float blend=yaw-first;
  if(blend<.001)drawAvatarPose(avatarView(first),cx,bottom,h,1,1);
  else{
    // A small squeeze suggests the foreshortening between the supplied poses.
    float squeeze=1-.065*sin(PI*blend);
    // Two half-transparent poses let the background show through the cat and
    // double its hat mid-turn. Keep one pose fully opaque at every point: the
    // leading view fades in on top during the first half of the turn, then the
    // trailing view fades out underneath during the second half.
    drawAvatarPose(avatarView(first),cx,bottom,h,constrain(2-2*blend,0,1),squeeze);
    drawAvatarPose(avatarView(first+1),cx,bottom,h,constrain(2*blend,0,1),squeeze);
  }
  if(alive)popMatrix();
}
// ---- Avatar life: breathing, hop with squash-and-stretch, and lean while turning ----
float avatarIdleMs=0,avatarLean=0,avatarPressX=0;
int avatarHopStarted=-99999,lastAvatarMeow=-99999;
void advanceAvatarLife(int deltaMs){
  float dt=min(deltaMs,100)/1000.0;avatarIdleMs+=deltaMs;
  // Lean into the turn, then settle upright.
  avatarLean=approach(avatarLean,constrain((avatarTargetYaw-avatarYaw)*.16,-.09,.09),12,dt);
}
void avatarHop(boolean meow){
  if(!liveFrame())return;
  if(millis()-avatarHopStarted<380)return;
  avatarHopStarted=millis();
  if(meow&&millis()-lastAvatarMeow>700){playMeow();lastAvatarMeow=millis();}
  heartPuff(screen==MENU?187:1050,screen==MENU?300:300,5);
}
// {y offset as a fraction of height, x scale, y scale} along a 460 ms hop timeline:
// anticipation squash, stretched rise, airborne arc, landing squash, settle.
float[] avatarHopPose(){
  float t=(millis()-avatarHopStarted)/460.0;
  if(t<0||t>=1)return new float[]{0,1,1};
  if(t<.16){float u=easeInOutSine(t/.16);return new float[]{0,1+.09*u,1-.1*u};}
  if(t<.72){float u=(t-.16)/.56,arc=sin(PI*u);return new float[]{-.12*arc,1-.05*arc,1+.07*arc};}
  float u=(t-.72)/.28,squash=sin(PI*u)*(1-u*.4);
  return new float[]{0,1+.08*squash,1-.09*squash};
}
void drawAvatarPose(int view,float cx,float bottom,float h,float opacity,float squeeze){
  PImage cat=catViews[selectedCat][view];if(cat==null)return;
  int[] crop=catCropBounds[selectedCat][view];float scale=h/cat.height;
  pushStyle();pushMatrix();imageMode(CORNER);tint(255,255*opacity);
  translate(cx,bottom-h);scale(squeeze,1);
  // Use the original registered canvas, not a trim box shifted by the tail.
  translate(-384*scale,-crop[1]*scale);scale(scale);
  image(cat,crop[0],crop[1],cat.width,cat.height);
  if(selectedAccessory==1&&view==0){
    PImage acc=accessoryImages[1];
    if(acc!=null)image(acc,376-280,205,560,365);
  }
  if(selectedHat>0){
    PImage hat=hats[selectedHat];boolean side=view==1||view==3;
    float headX=view==1?420:view==3?360:view==2?388:376;
    float hw=hatWidths[selectedHat]*(side?.76:1);
    float brimY=side?290:305;
    if(hat!=null){float hh=hw*hat.height/(float)hat.width;image(hat,headX-hw/2,brimY-hh*hatBrims[selectedHat],hw,hh);}
  }
  // Only front artwork is available for these accessories. Do not paste a
  // forward-facing collar, ear cups or glasses onto the side/back of the cat.
  if(selectedAccessory==2&&view==0){
    PImage acc=accessoryImages[2];
    if(acc!=null){
      pushMatrix();translate(376,608);rotate(.4);
      float aw=290,ah=aw*acc.height/(float)acc.width;image(acc,-aw*.5,0,aw,ah*.62,0,round(acc.height*.38),acc.width,acc.height);popMatrix();
    }
  }else if(selectedAccessory==3&&view==0){
    PImage acc=accessoryImages[3];
    if(acc!=null){
      pushMatrix();translate(376,455);rotate(.61);
      float aw=520,ah=aw*acc.height/(float)acc.width;image(acc,-aw*.60,-ah*.46,aw,ah);popMatrix();
    }
  }
  drawNewAccessory(selectedAccessory,view);
  popMatrix();popStyle();
}
