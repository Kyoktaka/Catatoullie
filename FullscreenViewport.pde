// Keep artwork and gameplay in their original canvas while fitting any display.
final int GAME_WIDTH=1280,GAME_HEIGHT=720;
float gameViewportScale(){return min(width/(float)GAME_WIDTH,height/(float)GAME_HEIGHT);}
int gamePointerX(int x){float fit=gameViewportScale();return floor((x-(width-GAME_WIDTH*fit)/2)/fit);}
int gamePointerY(int y){float fit=gameViewportScale();return floor((y-(height-GAME_HEIGHT*fit)/2)/fit);}
@Override protected void handleMouseEvent(processing.event.MouseEvent event){
  int x=gamePointerX(event.getX()),y=gamePointerY(event.getY());
  mouseX=x;mouseY=y;
  super.handleMouseEvent(new processing.event.MouseEvent(event.getNative(),event.getMillis(),event.getAction(),event.getModifiers(),x,y,event.getButton(),event.getCount()));
}
void drawFullscreenBorders(){
  float fit=gameViewportScale(),left=(width-GAME_WIDTH*fit)/2,top=(height-GAME_HEIGHT*fit)/2;
  pushMatrix();resetMatrix();pushStyle();noStroke();fill(INK);
  if(left>0){rect(0,0,left,height);rect(width-left,0,left,height);}
  if(top>0){rect(0,0,width,top);rect(0,height-top,width,top);}
  popStyle();popMatrix();
}
