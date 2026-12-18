void sceneBackground(PImage img,float shade) {cachedBackdrop(img,0,0,GAME_WIDTH,GAME_HEIGHT,shade);noStroke();fill(INK,shade);}
void panel(float x,float y,float w,float h) {
  pushStyle();stroke(INK);strokeWeight(3);fill(CREAM,248);rect(x,y,w,h,8);
  noFill();stroke(255,150);strokeWeight(1.5);rect(x+5,y+5,w-10,h-10,5);popStyle();
}
void label(String s,float x,float y,float sz,int c) {pushStyle();fill(c);textSize(sz);textAlign(CENTER,CENTER);s=tr(s);float tw=textWidth(s);if(tw>min(1120,2*min(x,GAME_WIDTH-x)-20))textSize(sz*min(1120,2*min(x,GAME_WIDTH-x)-20)/tw);text(s,x,y);popStyle();}
void title(String s,float x,float y,float sz,int c) {pushStyle();textFont(headingFont);label(s,x,y,sz,c);popStyle();}
boolean hit(float x,float y,float w,float h) {return mouseX>=x&&mouseX<=x+w&&mouseY>=y&&mouseY<=y+h;}
// Chunky storybook buttons: ink outline, a darker lip that reads as depth, a lift on
// hover and a press when held. The hit rectangle never moves with the art.
void button(String s,float x,float y,float w,float h,boolean enabled) {
  boolean live=liveFrame(),over=enabled&&hit(x,y,w,h),down=over&&mousePressed&&live;
  if(over)wantHandCursor();
  int face=!enabled?0xff66716d:over?GOLD:CREAM,lip=!enabled?0xff4b5553:over?0xffc4912c:0xffcdb78c;
  float press=down?3:0,lift=over&&!down&&live?-1:0;
  pushStyle();
  noStroke();fill(0,55);rect(x+2,y+5,w,h,9);
  stroke(INK);strokeWeight(3);fill(lip);rect(x,y+3+lift,w,h-3,8);
  fill(face);rect(x,y+press+lift,w,h-4,8);
  noStroke();fill(255,enabled?80:25);rect(x+8,y+press+lift+4,w-16,3,2);
  fittedLabel(s,x+w/2,y+(h-4)/2+press+lift,19,w-20,enabled?INK:0xffccd0c3);popStyle();
}
// Square HUD button with a drawn glyph: II becomes two pause bars.
void iconButton(String glyph,float x,float y,float w,float h){
  button(glyph.equals("II")?"":glyph,x,y,w,h,true);
  if(!glyph.equals("II"))return;
  boolean down=hit(x,y,w,h)&&mousePressed&&liveFrame();float lift=hit(x,y,w,h)&&!down&&liveFrame()?-1:0,press=down?3:0;
  pushStyle();noStroke();fill(INK);float cy=y+(h-4)/2+press+lift;rect(x+w/2-8,cy-8,5,16,1);rect(x+w/2+3,cy-8,5,16,1);popStyle();
}
void assetButton(PImage img,String s,float x,float y,float w,float h) {
  img=localizedButton(img,s);
  if(img==null){button(s,x,y,w,h,true);return;}
  boolean over=hit(x,y,w,h),live=liveFrame(),down=over&&mousePressed&&live;
  pushStyle();
  if(over){
    wantHandCursor();tint(255,221,120);
    // Lift and grow slightly toward the pointer; press settles it back down.
    float grow=live?(down?.985:1.035):1,lift=live&&!down?-3:0;
    noStroke();fill(0,60);rect(x+6,y+8,w-8,h-6,14);
    image(img,x+w*(1-grow)/2,y+h*(1-grow)/2+lift,w*grow,h*grow);
  }else image(img,x,y,w,h);
  noTint();popStyle();
}
void containImage(PImage img,float x,float y,float w,float h) {
  if(img==null)return;float scale=min(w/img.width,h/img.height);image(img,x+(w-img.width*scale)/2,y+(h-img.height*scale)/2,img.width*scale,img.height*scale);
}
